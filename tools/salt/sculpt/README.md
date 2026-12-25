# Where Salt's art comes from

Every carved piece in `assets/salt/` is code: signed-distance shapes and swept surfaces, painted in the same
script, then baked to a mesh and pictures. No outside models, no image generator. This folder is a copy of
the working scripts, not a tidy tool. Paths at the top of the scripts point at the machine they ran on.

## The pieces
| Script | What it carves |
|---|---|
| `p6.py`, `s6.py`, `s6w.py` | the locked look: captain (`hero`, `head*`), commodore (`villain`, `headc*`), deck, rails, ship goods, storm wave, quay, houses, cliffs. `beast` is the sea bull, which is not in the game |
| `p7.py` | Iven, Sada, Tern, Berrit and Pell's faces |
| `p8.py` | the six other classes: `w_<class>` is the weapon, `b_<class>` the hat and coat pieces |
| `p9.py` | the cutter, ketch, packet and the navy's hull |
| `p10.py` | Brine Ravel, the drake, the coil and the wicker beacon |
| `p11.py` | the islands: 26 landmarks in `isle_a`, `isle_b`, `isle_c`, and `ground` |
| `mk.py`, `core.py`, `kit2.py`, `kit3.py`, `salt.py`, `anat.py`, `room3.py`, `p1`-`p5`, `s1.py`, `hero.py` | the tools underneath |

## Bake
Python 3 with numpy, scipy, numba, scikit-image, pillow, xatlas and fast_simplification. In `core.py` set `OUT`,
the folder the bakes land in. In `bake.sh` set the folders and which script to run.
```sh
bash all6.sh hi            # p6 pieces, each at its own budget; then again with lo
bash bake.sh hi 1 2048 isle_a isle_b isle_c ground      # p11 (point bake.sh at p11.py); lo is .7 1024
```
`LOWF` is the share of triangles kept, the next number is the picture size. The exact `LOWF` for p7 to p10 was not
written down: match the triangle counts of the models in `assets/salt/`.

Then, from the repo root, with `SALT_MODELS` pointing at the bakes (trailing slash):
```sh
SALT_MODELS=/bakes/ SALT_OUT=/tmp/salt python3 tools/salt/rig.py hi lo
SALT_MODELS=/bakes/ SALT_OUT=/tmp/salt python3 tools/salt/place.py hi     # and lo
SALT_MODELS=/bakes/ SALT_OUT=/tmp/salt python3 tools/salt/isles.py hi     # and lo
```
Copy the files into `assets/salt/<hi|lo>/` and import. A new file needs an `.import` like its neighbours':
pictures `compress/mode=4`, `process/fix_alpha_border=false` where windows glow.

## Look at it
`look/` holds the picture tools, all run under `xvfb-run` with the real game scenes: `cap.gd` (moments in chapter one,
at sea and the last fight), `isle_cap.gd` (any shore by number), `kitshot.gd` (a kit of loose props).

## Traps
- A piece reads inside out if its faces run the wrong way: `flip` on a swept surface, `[:,::-1]` when writing a GLB.
- Sculpt axes are z up and front toward -y. In the game that is y up and front toward +z.
- Never scale a piece by a negative number to mirror it. The light goes wrong at the join. Mirror it in Python.
