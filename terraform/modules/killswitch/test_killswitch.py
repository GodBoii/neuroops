"""python3 -m unittest discover terraform/modules/killswitch

No AWS: boto3 is replaced by a fake account.
"""

import pathlib
import re
import sys
import unittest
from unittest import mock

HERE = pathlib.Path(__file__).parent
REPO = HERE.parents[2]
sys.path.insert(0, str(HERE / "lambda"))

with mock.patch.dict(sys.modules, {"boto3": mock.MagicMock()}):
    import killswitch


class Context:
    def get_remaining_time_in_millis(self):
        return 900_000


class KillSwitch(unittest.TestCase):
    def setUp(self):
        self.calls = []
        eks, ec2 = mock.MagicMock(), mock.MagicMock()
        tags = {"demo": {"Lifecycle": "ephemeral"}, "other": {}}
        eks.get_paginator.return_value.paginate.return_value = [{"clusters": list(tags)}]
        eks.describe_cluster.side_effect = lambda name: {"cluster": {"tags": tags[name]}}
        eks.list_nodegroups.return_value = {"nodegroups": []}
        eks.delete_cluster.side_effect = lambda name: self.calls.append(("cluster", name))
        self.find = ec2.get_paginator.return_value.paginate
        self.find.return_value = [{"Reservations": [{"Instances": [{"InstanceId": "i-gpu"}]}]}]
        ec2.terminate_instances.side_effect = lambda InstanceIds: self.calls.append(("instances", InstanceIds))
        for name, fake in (("eks", eks), ("ec2", ec2)):
            patch = mock.patch.object(killswitch, name, fake)
            patch.start()
            self.addCleanup(patch.stop)

    def test_deletes_the_cluster_then_the_gpu_node(self):
        # In this order: with the cluster alive, Karpenter would start another node.
        killswitch.handler({}, Context())
        self.assertEqual(self.calls, [("cluster", "demo"), ("instances", ["i-gpu"])])
        self.assertIn({"Name": "tag:Lifecycle", "Values": ["ephemeral"]}, self.find.call_args.kwargs["Filters"])

    def test_dry_run_deletes_nothing(self):
        with mock.patch.object(killswitch, "DRY_RUN", True):
            killswitch.handler({}, Context())
        self.assertEqual(self.calls, [])

    def test_every_karpenter_node_has_the_tag(self):
        classes = [
            (f, doc)
            for f in (REPO / "argocd/platform").rglob("*.yaml")
            for doc in re.split(r"^---$", f.read_text(), flags=re.M)
            if re.search(r"^kind: EC2NodeClass$", doc, flags=re.M)
        ]
        self.assertGreaterEqual(len(classes), 3)
        for f, doc in classes:
            self.assertRegex(doc, r"(?m)^    Lifecycle: ephemeral$", f"{f}: the kill switch would miss its nodes")


if __name__ == "__main__":
    unittest.main()
