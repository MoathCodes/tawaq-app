import hashlib
import json
import os
from pathlib import Path
import re
import shutil
import subprocess
import tempfile
import unittest
import zipfile

ROOT = Path(__file__).resolve().parents[2]
LINUX_INSTALLER = ROOT / 'tool/packaging/installers/linux/install.sh'
BOOTSTRAP = ROOT / 'website/public/install.sh'


def write_command(folder, name, body):
    path = folder / name
    path.write_text(f'#!/usr/bin/env bash\n{body}\n')
    path.chmod(0o755)


def linux_archive(folder):
    """The layout the Linux build job zips."""
    (folder / 'app/lib').mkdir(parents=True)
    (folder / 'icons/hicolor/16x16/apps').mkdir(parents=True)
    (folder / 'icons/hicolor/16x16/apps/tawaq.png').write_bytes(b'icon')
    for name in ['app/Tawaq', 'app/lib/libmpv.so', 'app/lib/libdartjni.so']:
        (folder / name).write_bytes(b'binary')
        (folder / name).chmod(0o755)
    shutil.copy(LINUX_INSTALLER, folder / 'install.sh')
    (folder / 'install.sh').chmod(0o755)


class Sandbox(unittest.TestCase):
    def setUp(self):
        folder = tempfile.TemporaryDirectory()
        self.addCleanup(folder.cleanup)
        self.root = Path(folder.name)
        self.bin, self.home, self.tmp = (self.root / name for name in ['bin', 'home', 'tmp'])
        for path in [self.bin, self.home, self.tmp]:
            path.mkdir()

    def run_script(self, script, *args):
        env = {'PATH': f'{self.bin}:{os.environ["PATH"]}', 'HOME': str(self.home),
               'TMPDIR': str(self.tmp)}
        return subprocess.run(['bash', str(script), *args], env=env, text=True,
                              stdin=subprocess.DEVNULL, capture_output=True, start_new_session=True)


class LinuxInstallerTests(Sandbox):
    def setUp(self):
        super().setUp()
        self.archive = self.root / 'archive'
        linux_archive(self.archive)

    def test_bundled_and_android_only_libraries_are_not_missing(self):
        write_command(self.bin, 'ldd', '''
[[ "$1" != *libdartjni.so ]] || echo "libjvm.so => not found"
[[ "$LD_LIBRARY_PATH" == */app/lib ]] || echo "libmpv.so => not found"''')
        result = self.run_script(self.archive / 'install.sh')
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertTrue((self.home / '.local/opt/tawaq/Tawaq').exists())

        autostart = self.home / '.config/autostart/me.moathdev.tawaq.desktop'
        autostart.parent.mkdir(parents=True)
        for app, stays in [(self.home / '.local/opt/tawaq', False), (Path('/opt/tawaq'), True)]:
            autostart.write_text(f'[Desktop Entry]\nExec="{app}/Tawaq" --autostart\n')
            result = self.run_script(self.archive / 'install.sh', '--uninstall')
            self.assertEqual(result.returncode, 0, result.stderr)
            self.assertFalse((self.home / '.local/opt/tawaq').exists())
            self.assertEqual(autostart.exists(), stays, 'only the entry of this copy goes')

    def test_names_the_packages_for_missing_sound_libraries(self):
        write_command(self.bin, 'ldd', '''
for name in libasound.so.2 libpulse.so.0 libpipewire-0.3.so.0; do echo "$name => not found"; done''')
        write_command(self.bin, 'apt-get', 'exit 1')
        result = self.run_script(self.archive / 'install.sh')
        self.assertIn('libasound2t64 libpipewire-0.3-0t64 libpulse0', result.stdout)

    def test_an_older_linux_is_refused_with_the_reason(self):
        write_command(self.bin, 'ldd', '''
echo "$1: /lib/libc.so.6: version \\`GLIBC_2.38' not found (required by $1)"''')
        result = self.run_script(self.archive / 'install.sh')
        self.assertEqual(result.returncode, 1)
        self.assertIn('Ubuntu 24.04', result.stderr)


@unittest.skipUnless(os.uname().sysname == 'Linux' and os.uname().machine == 'x86_64',
                     'The bootstrap picks the archive of the computer it runs on')
class BootstrapTests(Sandbox):
    def serve(self, latest, releases, files=()):
        """A curl that answers from files instead of the network."""
        site = self.root / 'site'
        site.mkdir()
        # One release to a page, so that finding a later one needs paging.
        for page, release in enumerate([*releases, None], start=1):
            (site / f'releases-{page}').write_text(json.dumps([release] if release else []))
        if latest is not None:
            (site / 'latest').write_text(json.dumps(latest))
        for name, data in dict(files).items():
            (site / name).write_bytes(data)
        write_command(self.bin, 'curl', f'''
output=""; url=""
while [[ $# -gt 0 ]]; do
  case "$1" in -o) output="$2"; shift ;; --retry|--retry-delay) shift ;; -*) ;; *) url="$1" ;; esac
  shift
done
name="${{url##*/}}"
[[ "$name" != *page=* ]] || name="releases-${{name##*page=}}"
file="{site}/$name"
[[ -f "$file" ]] || exit 22
if [[ -n "$output" ]]; then cp "$file" "$output"; else cat "$file"; fi''')

    @staticmethod
    def release(tag, *names):
        base = f'https://github.com/MoathCodes/tawaq-app/releases/download/{tag}'
        return {'tag_name': tag, 'assets': [{'browser_download_url': f'{base}/{n}'} for n in names]}

    def test_says_when_no_release_has_this_platform(self):
        self.serve(None, [self.release('v1', 'tawaq-1-windows-x64-setup.exe', 'SHA256SUMS')])
        result = self.run_script(BOOTSTRAP)
        self.assertEqual(result.returncode, 1)
        self.assertIn('No Tawaq release has an installer for this computer yet', result.stderr)

    def test_installs_from_a_beta_until_there_is_a_stable_release(self):
        archive = self.root / 'archive'
        linux_archive(archive)
        name = 'tawaq-2-linux-x64.zip'
        with zipfile.ZipFile(self.root / name, 'w') as bundle:
            for path in archive.rglob('*'):
                if path.is_file():
                    bundle.write(path, Path('tawaq-2-linux-x64') / path.relative_to(archive))
        data = (self.root / name).read_bytes()
        self.serve(None, [self.release('v2-windows', 'tawaq-3-windows-x64-setup.exe'),
                          self.release('v2', name, 'SHA256SUMS')],
                   {name: data, 'SHA256SUMS': f'{hashlib.sha256(data).hexdigest()}  {name}\n'.encode()})
        result = self.run_script(BOOTSTRAP, '--skip-dependencies')
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertTrue((self.home / '.local/opt/tawaq/lib/libmpv.so').exists())
        self.assertEqual(list(self.tmp.iterdir()), [], 'the download stays behind')

    def test_refuses_a_changed_archive(self):
        name = 'tawaq-2-linux-x64.zip'
        self.serve(self.release('v2', name, 'SHA256SUMS'), [],
                   {name: b'changed', 'SHA256SUMS': f'{"0" * 64}  {name}\n'.encode()})
        result = self.run_script(BOOTSTRAP)
        self.assertEqual(result.returncode, 1)
        self.assertIn('did not match', result.stderr)


class PackageVersionTests(Sandbox):
    def build(self, script, version):
        root = self.root / f'repo-{version}'
        bundle = root / 'build/linux/x64/release/bundle'
        bundle.mkdir(parents=True)
        (bundle / 'Tawaq').write_bytes(b'binary')
        shutil.copytree(ROOT / 'linux/icons', root / 'linux/icons')
        (root / 'tool/packaging').mkdir(parents=True)
        shutil.copy(ROOT / 'tool/packaging' / script, root / 'tool/packaging' / script)
        (root / 'pubspec.yaml').write_text(f'name: tawaq\nversion: {version}+1\n')
        result = self.run_script(root / 'tool/packaging' / script)
        self.assertEqual(result.returncode, 0, result.stderr)
        return root / 'dist'

    def versions(self, script, read):
        return [read(self.build(script, v)) for v in ['1.0.0-beta.9', '1.0.0-beta.10', '1.0.0', '1.0.1']]

    @unittest.skipUnless(shutil.which('dpkg-deb'), 'needs dpkg')
    def test_debian_upgrades_from_every_older_version(self):
        def read(dist):
            package, = dist.glob('*.deb')
            return subprocess.check_output(['dpkg-deb', '-f', str(package), 'Version'], text=True).strip()
        # The first entry is what beta.8 was published as.
        versions = ['1.0.0-beta.8-12', *self.versions('build-deb.sh', read)]
        for older, newer in zip(versions, versions[1:]):
            subprocess.run(['dpkg', '--compare-versions', older, 'lt', newer], check=True)

    @unittest.skipUnless(shutil.which('zstd'), 'needs zstd')
    def test_arch_versions(self):
        def read(dist):
            info = (dist / 'arch-staging/.PKGINFO').read_text()
            return re.search(r'^pkgver = (.+)$', info, re.M).group(1)
        versions = self.versions('build-arch.sh', read)
        self.assertEqual(versions, ['1:1.0.0beta.9-1', '1:1.0.0beta.10-1', '1:1.0.0-1', '1:1.0.1-1'])
        if shutil.which('vercmp'):
            versions.insert(0, '1.0.0.beta.8-12')
            for older, newer in zip(versions, versions[1:]):
                self.assertEqual(subprocess.check_output(['vercmp', older, newer], text=True).strip(), '-1')

    @unittest.skipUnless(shutil.which('rpmbuild'), 'needs rpmbuild')
    def test_rpm_file_names_survive_github(self):
        dist = self.build('build-rpm.sh', '1.0.0-beta.9')
        package, = dist.glob('*.rpm')
        self.assertNotIn('~', package.name)
        version = subprocess.check_output(
            ['rpm', '-qp', '--qf', '%{EPOCH}:%{VERSION}', str(package)], text=True)
        self.assertEqual(version, '1:1.0.0~beta.9')


if __name__ == '__main__':
    unittest.main()
