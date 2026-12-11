"""Checks that drawing a zsh prompt stays fast (no process started per prompt).

Run: python3 -m unittest discover -s tests -v
"""

import base64
import shutil
import subprocess
import unittest
from pathlib import Path

REPO = Path(__file__).resolve().parent.parent
WEZTERM = REPO / "oh-my-zsh" / "wezterm.zsh"
ZSHRC = REPO / "oh-my-zsh" / ".zshrc"


def zsh(script):
    # PATH is emptied after sourcing, so any id/hostname/base64 call fails loudly.
    return subprocess.run(
        # -i: wezterm.zsh only loads in interactive shells. -f: no ~/.zshrc.
        ["zsh", "-f", "-i", "-c", f"source {WEZTERM}; path=(); {script}"],
        stdin=subprocess.DEVNULL,
        capture_output=True, text=True, env={"HOME": "/nonexistent", "TERM": "xterm"},
    )


@unittest.skipUnless(shutil.which("zsh"), "zsh not installed")
class WeztermHooksStartNoProcess(unittest.TestCase):
    def test_precmd_and_preexec_need_no_programs(self):
        out = zsh('__wezterm_user_vars_precmd; __wezterm_user_vars_preexec "git status"')
        self.assertEqual(out.returncode, 0, out.stderr)
        self.assertEqual(out.stderr, "")
        self.assertIn("WEZTERM_USER=", out.stdout)
        self.assertIn("WEZTERM_PROG=" + base64.b64encode(b"git status").decode(), out.stdout)

    def test_pure_zsh_base64_matches_python(self):
        samples = ["", "a", "ab", "abc", "abcd", "ls -la ~/x | grep \"y\"", "héllo ❯ 日本語", "x" * 200]
        for s in samples:
            with self.subTest(s=s):
                out = zsh('__wezterm_b64 "$1"; print -rn -- $REPLY'.replace("$1", s.replace('"', '\\"')))
                self.assertEqual(out.stderr, "")
                self.assertEqual(out.stdout, base64.b64encode(s.encode()).decode())


class AutosuggestRebindOnce(unittest.TestCase):
    def test_manual_rebind_set_before_oh_my_zsh(self):
        text = ZSHRC.read_text()
        self.assertIn("ZSH_AUTOSUGGEST_MANUAL_REBIND=1", text)
        self.assertLess(text.index("ZSH_AUTOSUGGEST_MANUAL_REBIND=1"),
                        text.index("source $ZSH/oh-my-zsh.sh"))


if __name__ == "__main__":
    unittest.main()
