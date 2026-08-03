import sys
import unittest
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / "scripts"))

from check_roblox_antipatterns import scan_text


class AntiPatternCheckTests(unittest.TestCase):
    def test_validated_remote_profile_release_and_lifecycle_cleanup_are_clean(self):
        findings = scan_text(
            """local connection
connection = Remote.OnServerEvent:Connect(function(player, amount)
    if typeof(amount) ~= \"number\" then return end
end)

local profile = ProfileStore:LoadProfileAsync(player.UserId)
profile:Release()

function Controller:Destroy()
    connection:Disconnect()
end
""",
            "clean.luau",
        )

        self.assertEqual(findings, [])

    def test_unvalidated_remote_handler_is_reported(self):
        findings = scan_text(
            """Remote.OnServerEvent:Connect(function(player, amount)
    giveCoins(player, amount)
end)
""",
            "remote.luau",
        )

        self.assertTrue(any(finding.rule == "remote-validation" for finding in findings))

    def test_profile_load_without_release_is_reported(self):
        findings = scan_text(
            """local profile = ProfileStore:LoadProfileAsync(player.UserId)
return profile
""",
            "profile.luau",
        )

        self.assertTrue(any(finding.rule == "profile-release" for finding in findings))

    def test_lifecycle_connection_without_disconnect_is_reported(self):
        findings = scan_text(
            """local connection = Signal.Event:Connect(function()
    self:Refresh()
end)

function Controller:Destroy()
    self.label:Destroy()
end
""",
            "controller.luau",
        )

        self.assertTrue(any(finding.rule == "connection-cleanup" for finding in findings))

    def test_rule_suppression_comment_prevents_findings(self):
        findings = scan_text(
            """-- roblox-lint: ignore remote-validation
Remote.OnServerEvent:Connect(function(player, amount)
    trustedServerCall(player, amount)
end)
""",
            "suppressed.luau",
        )

        self.assertEqual(findings, [])


if __name__ == "__main__":
    unittest.main()
