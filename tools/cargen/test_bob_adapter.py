"""python -m unittest discover -s tools/cargen -p "test_*.py" """
import re
import sys
import unittest
from pathlib import Path

sys.path.insert(0, str(Path(__file__).parent))
from bob_adapter import AdapterError, adapt, linear, pieces_of  # noqa: E402

FORMA = Path(__file__).resolve().parents[1] / "forma"
CARS = sorted(p.stem for p in FORMA.glob("*.forma"))

SMALL = '''# comment
_a = box(1, 1, 1)
trim = _a | mat("chrome", color=(0.5, 0.5, 0.5), metallic=1)
  | add(box(2, 2, 2) | bevel(all, 0.1) | mat("glass", color=(1, 1, 1)))
  | group("car")
_wheel = box(3, 3, 3) | mat("tyre", color=(0, 0, 0))
  | add(box(1, 1, 1) | mat("rim", color=(1, 1, 1)))
wheel_fl = inst(_wheel, at=(-1, 2, 0.3), rot=(0, 0, 180), name="wheel_fl", group="car/wheels")
wheel_fr = inst(_wheel, at=(1, 2, 0.3), name="wheel_fr", group="car/wheels")
'''


class Small(unittest.TestCase):
    def test_splits_a_part_by_material(self):
        game, _, man = adapt(SMALL)
        self.assertEqual(man["parts"], [{"name": "trim", "group": "car", "pieces": ["trim__0", "trim__1"]}])
        self.assertEqual(man["materials"], ["chrome", "glass", "tyre", "rim"])
        self.assertIn("trim__1 = box(2, 2, 2)\n  | bevel(all, 0.1)\n  | smooth(angle=35)\n  | mat(\"m1\"", game)

    def test_wheel_is_written_once_for_the_game_and_placed_for_pictures(self):
        game, scene, man = adapt(SMALL)
        self.assertEqual(game.count("wheel__0 ="), 1)
        self.assertNotIn("wheel_fl", game)
        self.assertEqual(man["wheels"][0], {"name": "wheel_fl", "at": [-1, 2, 0.3], "rot": [0, 0, 180],
                                            "group": "car/wheels", "pieces": ["wheel__0", "wheel__1"]})
        self.assertIn("wheel_fl__1 = _wheel__1 | rot(0, 0, 180) | move(-1, 2, 0.3)", scene)

    def test_colours_become_linear(self):
        self.assertAlmostEqual(linear(0.93), 0.84809, places=4)     # what Forma wrote for the 64 Coupe
        self.assertIn("color=(0.214041, 0.214041, 0.214041)", adapt(SMALL)[0])

    def test_later_transforms_move_every_piece(self):
        pieces, _ = pieces_of('box(1) | mat("a", color=(1, 1, 1)) | add(box(2) | mat("b", color=(1, 1, 1))) | rot(1, 2, 3)')
        self.assertEqual([p["ops"] for p in pieces], [["rot(1, 2, 3)"]] * 2)

    def test_a_last_mat_covers_the_whole_part(self):
        pieces, _ = pieces_of('box(1) | add(box(2) | mat("a", color=(1, 1, 1))) | smooth(angle=40) | mat("b", color=(0, 0, 0))')
        self.assertEqual(len(pieces), 1)
        self.assertEqual(pieces[0]["mat"]["name"], "b")
        self.assertEqual(len(pieces[0]["ops"]), 2)

    def test_a_part_keeps_its_own_smoothing(self):
        game, _, _ = adapt('a = box(1) | smooth(angle=60) | mat("x", color=(1, 1, 1)) | group("car")\n')
        self.assertIn("smooth(angle=60)", game)
        self.assertNotIn("smooth(angle=35)", game)

    def test_unknown_operation_is_an_error(self):
        with self.assertRaises(AdapterError):
            adapt('a = box(1) | deform(2) | mat("x", color=(1, 1, 1))\n')


class EveryCar(unittest.TestCase):
    def test_every_car_adapts(self):
        self.assertEqual(len(CARS), 11)
        for car in CARS:
            with self.subTest(car):
                game, scene, man = adapt((FORMA / f"{car}.forma").read_text(encoding="utf-8"))
                for text in (game, scene):
                    self.assertIsNone(re.search(r"\b(inst|group)\(", text))
                    for st in re.split(r"^(?=\w+ = )", text, flags=re.M):
                        self.assertLessEqual(len(re.findall(r"^  \| mat\(", st, flags=re.M)), 1)
                self.assertEqual([w["name"] for w in man["wheels"]], ["wheel_fl", "wheel_fr", "wheel_rl", "wheel_rr"])
                self.assertIn("paint", man["materials"])


if __name__ == "__main__":
    unittest.main()
