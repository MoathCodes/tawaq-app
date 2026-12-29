"""The icon files in the repository are the ones the renderer draws."""
import tempfile
import unittest
from pathlib import Path

import numpy as np
from PIL import Image

import tawaq_icon

REPO = Path(__file__).resolve().parents[2]


class InstalledIconsTest(unittest.TestCase):
    def test_repository_matches_a_fresh_drawing(self):
        with tempfile.TemporaryDirectory() as tmp:
            fresh = Path(tmp)
            tawaq_icon.install(fresh)
            drawn = {p.relative_to(fresh) for p in fresh.rglob('*') if p.suffix in ('.png', '.ico', '.svg')}
            self.assertGreater(len(drawn), 60)
            shipped = {p.relative_to(REPO) for p in (REPO / 'assets/app_icons').iterdir()}
            self.assertEqual({p for p in drawn if p.parts[1] == 'app_icons'}, shipped)
            for path in drawn:
                with self.subTest(path=str(path)):
                    if path.suffix == '.svg':
                        self.assertEqual((fresh / path).read_text(), (REPO / path).read_text())
                        continue
                    ours, theirs = Image.open(fresh / path), Image.open(REPO / path)
                    self.assertEqual(ours.info.get('Software'), theirs.info.get('Software'))
                    if path.suffix == '.ico':
                        self.assertEqual(ours.ico.sizes(), theirs.ico.sizes())
                    a, b = (np.asarray(i.convert('RGBA'), np.int16) for i in (ours, theirs))
                    self.assertEqual(a.shape, b.shape)
                    self.assertLess(np.abs(a - b).mean(), 1)


if __name__ == '__main__':
    unittest.main()
