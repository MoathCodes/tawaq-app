import unittest

from download_candidate import ARTIFACTS, validate_candidate

REPO, SHA = 'MoathCodes/tawaq-app', 'a' * 40


def run(**changes):
    return {'id': 7, 'repository': {'full_name': REPO}, 'head_repository': {'full_name': REPO},
            'path': '.github/workflows/build-desktop.yml', 'head_branch': 'main', 'head_sha': SHA,
            'event': 'workflow_dispatch', 'status': 'completed', 'conclusion': 'success', **changes}


class CandidateTests(unittest.TestCase):
    def check(self, build, artifacts):
        validate_candidate(build, artifacts, REPO, '7', SHA)

    def test_only_a_complete_build_of_the_released_commit(self):
        complete = [{'name': name, 'expired': False} for name in ARTIFACTS]
        self.check(run(), complete)
        for build, artifacts in [
                (run(head_sha='b' * 40), complete),
                (run(conclusion='failure'), complete),
                (run(head_branch='feature'), complete),
                (run(), complete[1:]),
                (run(), [{**complete[0], 'expired': True}, *complete[1:]])]:
            with self.assertRaises(ValueError):
                self.check(build, artifacts)


if __name__ == '__main__':
    unittest.main()
