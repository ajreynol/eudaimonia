"""Check the generator's directory boundary and repository launchers offline."""

from pathlib import Path
import hashlib
import os
import shutil
import subprocess
import tempfile
import unittest


ROOT = Path(__file__).resolve().parents[1]


class LayoutTests(unittest.TestCase):
    def setUp(self):
        temporary = tempfile.TemporaryDirectory(prefix="new checker layout ")
        self.addCleanup(temporary.cleanup)
        self.work = Path(temporary.name)
        self.tool = self.work / "standalone tool"
        shutil.copytree(
            ROOT / "new_checker", self.tool,
            ignore=shutil.ignore_patterns("checkers", "__pycache__"),
        )

    def invoke(self, command, *args, cwd=None):
        return subprocess.run(
            [str(command), *args], cwd=cwd or self.work,
            text=True, capture_output=True,
        )

    def test_standalone_defaults_and_output_from_another_directory(self):
        config = self.tool / "config.sh"
        config.write_text(config.read_text().replace('CHECKER="MyChecker"', 'CHECKER="Local"'))
        result = self.invoke(self.tool / "new-checker.sh", "--dummy-rule")
        self.assertEqual(result.returncode, 0, result.stderr)
        project = self.tool / "checkers/Local"
        self.assertTrue((project / "lakefile.toml").is_file())
        toolchain = (project / "lean-toolchain").read_text().strip()
        self.assertRegex(toolchain, r"^leanprover/lean4:v\d+\.\d+\.\d+$")
        verification = project / "verification"
        self.assertEqual((verification / "lean-toolchain").read_text().strip(), toolchain)
        release = toolchain.split(":")[1]
        self.assertIn(f'rev = "{release}"', (verification / "lakefile.toml").read_text())
        self.assertTrue((project / "install/defs/MyCalculus.eo").is_file())
        self.assertIn("standalone tool/checkers/Local", result.stdout)
        self.assertFalse((self.work / "checkers").exists())

    def test_standalone_spec_from_tool_directory(self):
        result = self.invoke(
            self.tool / "new-checker.sh", "--checker", "Demo", "--calculus", "Hello",
            "--spec", "examples/hello", cwd=self.tool,
        )
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertEqual(
            (self.tool / "examples/hello/Hello.eo").read_bytes(),
            (self.tool / "checkers/Demo/install/defs/Hello.eo").read_bytes(),
        )
        listed = self.invoke(self.tool / "run-ci.sh", "--list")
        self.assertEqual(listed.returncode, 0, listed.stderr)
        self.assertIn("Basic:Hello:examples/hello:", listed.stdout)

    def test_launcher_preserves_relative_paths_and_exit_status(self):
        shutil.copytree(self.tool / "examples/hello", self.work / "input spec")
        launcher = ROOT / "scripts/new-checker.sh"
        result = self.invoke(
            launcher, "--checker", "Demo", "--calculus", "Hello",
            "--spec", "input spec", "--out", "output projects",
        )
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertEqual(
            (self.work / "input spec/Hello.eo").read_bytes(),
            (self.work / "output projects/Demo/install/defs/Hello.eo").read_bytes(),
        )
        rejected = self.invoke(launcher, "--unknown-option")
        self.assertEqual(rejected.returncode, 2)
        self.assertIn("unrecognized option", rejected.stderr)

    def test_cpc_invariants_default_opt_out_and_mini(self):
        for checker, options, seeded in (
            ("Seeded", ["--mini", "--mini-rules", "contra"], True),
            ("Custom", ["--no-cpc-invariants"], False),
            ("Enabled", ["--no-cpc-invariants", "--cpc-invariants", "--theorems", "none"], True),
        ):
            with self.subTest(checker=checker):
                result = self.invoke(self.tool / "new-checker.sh", "--checker", checker,
                                     "--calculus", "Logic", "--dummy-rule", *options)
                self.assertEqual(result.returncode, 0, result.stderr)
                project = self.tool / "checkers" / checker
                self.assertNotIn("[[require]]", (project / "lakefile.toml").read_text())
                self.assertIn('name = "mathlib"',
                              (project / "verification/lakefile.toml").read_text())
                core = (project / "Logic/Proofs/CheckerCore.lean").read_text()
                support = (project / "Logic/Proofs/RuleSupport/Support.lean").read_text()
                if seeded:
                    self.assertIn("structure CmdStepFacts", core)
                    self.assertNotIn("CheckerFactsUnspecified", core)
                    self.assertIn("RuleSupport.Contract", support)
                    self.assertTrue((project / "Logic/Proofs/Invariants/Stability.lean").is_file())
                else:
                    self.assertIn("CheckerFactsUnspecified", core)
                    self.assertIn("RuleObligationUnspecified", support)
                    self.assertFalse((project / "Logic/Proofs/RuleSupport/Contract.lean").exists())
                if checker == "Seeded":
                    mini = (project / "LogicMini/Proofs/CheckerCore.lean").read_text()
                    self.assertIn("import LogicMini.Proofs.CheckerState", mini)
                    self.assertNotIn("import Logic.", mini)

    def test_datatypes_are_left_out_by_flag_or_by_the_semantics(self):
        generator = self.tool / "new-checker.sh"
        exclude = "(define-feature datatypes :exclude)"
        stock = (self.tool / "defs/smt.eos").read_text()
        # The flag writes the form; a semantics that has it needs no flag.
        for checker, spec, options, excluded in (
            ("Kept", "scoped", [], False),
            ("Dropped", "scoped", ["--no-datatypes"], True),
            ("Implied", "hello", [], True),
            ("Both", "hello", ["--no-datatypes"], True),
        ):
            with self.subTest(checker=checker):
                calculus = spec.capitalize()
                result = self.invoke(generator, "--checker", checker, "--calculus", calculus,
                                     "--spec", self.tool / "examples" / spec, *options)
                self.assertEqual(result.returncode, 0, result.stderr)
                project = self.tool / "checkers" / checker
                semantics = (project / f"install/defs/{calculus}.eos").read_text()
                smt = (project / "install/defs/smt.eos").read_text()
                profile = (project / "install/defs/profile.conf").read_text()
                self.assertEqual(semantics.count(exclude), 1 if excluded else 0)
                self.assertIn(f'PROFILE_DATATYPES={"no" if excluded else "yes"}\n', profile)
                if excluded:
                    self.assertLess(smt.count(":keep"), stock.count(":keep"))
                    self.assertEqual(smt.count("(define-"), stock.count("(define-"))
                else:
                    self.assertEqual(smt, stock)
                for name in ("StaticTyping", "TypeDefaultArms", "TypeDefaults"):
                    proof = (project / f"{calculus}/Proofs/{name}.lean").read_text()
                    self.assertNotRegex(proof, r"\$(begin|else|end) datatypes")
                    if name == "TypeDefaults":
                        self.assertEqual("type_default_induct" in proof, not excluded)

        # The specification the projects were generated from is untouched.
        self.assertNotIn(exclude, (self.tool / "examples/scoped/Scoped.eos").read_text())
        self.assertEqual(stock, (self.tool / "defs/smt.eos").read_text())

        # A specification's own profile can leave them out, and a flag outranks it.
        spec = self.work / "spec"
        shutil.copytree(self.tool / "examples/scoped", spec)
        for checker, said, options, excluded in (
            ("ByProfile", "no", [], True),
            ("FlagOff", "yes", ["--no-datatypes"], True),
            ("FlagOn", "no", ["--datatypes"], False),
        ):
            with self.subTest(checker=checker):
                (spec / "profile").write_text(f'PROFILE_DATATYPES="{said}"\n')
                result = self.invoke(generator, "--checker", checker, "--calculus", "Scoped",
                                     "--spec", spec, *options)
                self.assertEqual(result.returncode, 0, result.stderr)
                semantics = self.tool / "checkers" / checker / "install/defs/Scoped.eos"
                self.assertEqual(exclude in semantics.read_text(), excluded)

        # Asking for datatypes a semantics leaves out is refused before writing.
        result = self.invoke(generator, "--checker", "Clash", "--calculus", "Hello",
                             "--spec", self.tool / "examples/hello", "--datatypes")
        self.assertEqual(result.returncode, 2)
        self.assertIn(exclude, result.stderr)
        self.assertFalse((self.tool / "checkers/Clash").exists())

    def test_force_reports_what_it_refuses_and_regenerates_otherwise(self):
        generator = self.tool / "new-checker.sh"
        common = ["--calculus", "Logic", "--dummy-rule", "--out", "out", "--force"]
        # An existing directory with no rule proofs yet used to make --force
        # exit 1 with no message: the proof count was a find over a missing
        # directory, and pipefail plus set -e ended the script there.
        (self.work / "out/Empty").mkdir(parents=True)
        result = self.invoke(generator, "--checker", "Empty", *common)
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertTrue((self.work / "out/Empty/lakefile.toml").is_file())

        (self.work / "out/Repo/.git").mkdir(parents=True)
        result = self.invoke(generator, "--checker", "Repo", *common)
        self.assertEqual(result.returncode, 1)
        self.assertIn("a git repository", result.stderr)
        self.assertIn("--into", result.stderr)
        self.assertTrue((self.work / "out/Repo/.git").is_dir())

    def test_into_fills_a_fresh_repository_and_deletes_nothing(self):
        generator = self.tool / "new-checker.sh"
        repo = self.work / "my repo"
        (repo / ".git").mkdir(parents=True)
        (repo / ".git/marker").write_text("kept")
        (repo / "LICENSE").write_text("kept")
        result = self.invoke(generator, "--checker", "Mine", "--calculus", "Logic",
                             "--dummy-rule", "--into", "my repo")
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertTrue((repo / "lakefile.toml").is_file())
        self.assertTrue((repo / "install/defs/Logic.eo").is_file())
        self.assertFalse((repo / "Mine").exists())
        self.assertEqual((repo / ".git/marker").read_text(), "kept")
        self.assertEqual((repo / "LICENSE").read_text(), "kept")
        self.assertIn("Nothing has been committed", result.stdout)
        agents = (repo / "AGENTS.md").read_text()
        self.assertIn("install/install-logic.sh", agents)
        self.assertNotRegex(agents, r"@[A-Z_]+@")
        self.assertEqual((repo / "CLAUDE.md").read_text(), "@AGENTS.md\n")

        crowded = self.work / "crowded"
        crowded.mkdir()
        (crowded / "README.md").write_text("mine")
        result = self.invoke(generator, "--checker", "Mine", "--calculus", "Logic",
                             "--into", "crowded")
        self.assertEqual(result.returncode, 1)
        self.assertIn("README.md", result.stderr)
        self.assertEqual((crowded / "README.md").read_text(), "mine")
        self.assertEqual(sorted(p.name for p in crowded.iterdir()), ["README.md"])

        for extra in (["--out", "x"], ["--force"], ["--clobber"]):
            with self.subTest(extra=extra):
                result = self.invoke(generator, "--checker", "Mine", "--calculus", "Logic",
                                     "--into", "my repo", *extra)
                self.assertEqual(result.returncode, 2)

        result = self.invoke(generator, "--checker", "Mine", "--calculus", "Logic",
                             "--into", "missing")
        self.assertEqual(result.returncode, 1)
        self.assertIn("does not exist", result.stderr)
        self.assertFalse((self.work / "missing").exists())

    def test_setup_runs_from_any_directory_and_reuses_compiler(self):
        result = self.invoke(self.tool / "new-checker.sh", "--checker", "Demo",
                             "--calculus", "Logic", "--dummy-rule")
        self.assertEqual(result.returncode, 0, result.stderr)
        project = self.tool / "checkers/Demo"
        commands = {
            "install/get-eo-compiler.sh": (
                'mkdir -p install/deps\n'
                'touch install/deps/driver.py install/deps/compiler\n'
                'chmod +x install/deps/compiler\n'
                'printf "%s\\n" "EOC_DRIVER=install/deps/driver.py" '
                '"EOC_ETHOS_EOC=install/deps/compiler" > install/deps/eoc-env.sh\n'
                'echo compiler >> calls'
            ),
            "install/install-logic.sh": 'echo "install $*" >> calls',
            "scripts/build.sh": 'echo "build $*" >> calls',
            "scripts/prepare-verification.sh": 'echo verification >> calls',
        }
        for name, body in commands.items():
            (project / name).write_text('#!/usr/bin/env bash\nset -eu\n' + body + '\n')
        commands_dir = self.work / "bin"
        commands_dir.mkdir()
        lake = commands_dir / "lake"
        lake.write_text('#!/usr/bin/env bash\nexit 0\n')
        lake.chmod(0o755)
        env = {**os.environ, "PATH": str(commands_dir) + os.pathsep + os.environ["PATH"]}
        for args in (("--jobs", "2"), ("--proofs", "--jobs=3"), ()):
            result = subprocess.run([str(project / "scripts/setup.sh"), *args],
                                    cwd=self.work, env=env, text=True, capture_output=True)
            self.assertEqual(result.returncode, 0, result.stdout + result.stderr)
        self.assertEqual((project / "calls").read_text().splitlines(),
                         ["compiler", "install --jobs 2", "build ",
                          "install --jobs 3", "build ", "verification", "build Logic.ApiCorrect",
                          "install ", "build "])

    def test_maintenance_launchers_forward_arguments(self):
        for name, option in (("run-ci.sh", "--list"), ("bump-eoc.sh", "--help")):
            with self.subTest(command=name):
                direct = self.invoke(self.tool / name, option)
                wrapped = self.invoke(ROOT / "scripts" / name, option)
                self.assertEqual(direct.returncode, 0, direct.stderr)
                self.assertEqual(wrapped.returncode, 0, wrapped.stderr)
                self.assertEqual(wrapped.stdout, direct.stdout)

    def test_standalone_bump_updates_its_own_inputs(self):
        # Supply a local download fixture so this exercises the updater's real
        # file writes without changing a compiler pin or requiring the network.
        fixtures = self.work / "downloads"
        fixtures.mkdir()
        smt = (self.tool / "defs/smt.eos").read_bytes() + b"\n; fixture\n"
        cpc_semantics = (self.tool / "examples/cpc/Cpc.eos").read_bytes()
        original_smt = (self.tool / "defs/smt.eos").read_bytes()
        pin_only = self.invoke(self.tool / "bump-eoc.sh", "--commit", "b" * 40)
        self.assertEqual(pin_only.returncode, 0, pin_only.stdout + pin_only.stderr)
        self.assertEqual(original_smt, (self.tool / "defs/smt.eos").read_bytes())
        self.assertEqual(cpc_semantics, (self.tool / "examples/cpc/Cpc.eos").read_bytes())
        (fixtures / "smt.eos").write_bytes(smt)
        shutil.copyfile(self.tool / "examples/cpc/Cpc.eos", fixtures / "development-cpc.eos")
        commands = self.work / "bin"
        commands.mkdir()
        curl = commands / "curl"
        curl.write_text(
            '#!/usr/bin/env python3\n'
            'from pathlib import Path\n'
            'import os, shutil, sys\n'
            'shutil.copyfile(Path(os.environ["LAYOUT_DOWNLOADS"]) / '
            'sys.argv[2].rsplit("/", 1)[-1], sys.argv[4])\n'
        )
        curl.chmod(0o755)
        commit = "a" * 40
        result = subprocess.run(
            [str(self.tool / "bump-eoc.sh"), "--commit", commit, "--refresh-smt"],
            cwd=self.work, text=True, capture_output=True,
            env={**os.environ, "PATH": str(commands) + os.pathsep + os.environ["PATH"],
                 "LAYOUT_DOWNLOADS": str(fixtures)},
        )
        self.assertEqual(result.returncode, 0, result.stdout + result.stderr)
        self.assertEqual((self.tool / "defs/smt.eos").read_bytes(), smt)
        self.assertEqual(sorted(self.tool.glob("examples/*/smt.eos")), [])
        digest = hashlib.md5((ROOT / "new_checker/defs/smt.eos").read_bytes()).hexdigest()
        self.assertIn(digest, (self.tool / "new-checker.sh").read_text())
        self.assertIn(digest, (self.tool / "templates/install/install-sig.sh.in").read_text())
        self.assertIn(commit, (self.tool / "templates/install/get-eo-compiler.sh.in").read_text())
        self.assertEqual(cpc_semantics, (self.tool / "examples/cpc/Cpc.eos").read_bytes())
        self.assertFalse((self.work / "templates").exists())
        self.assertFalse((self.work / "examples").exists())


if __name__ == "__main__":
    unittest.main()
