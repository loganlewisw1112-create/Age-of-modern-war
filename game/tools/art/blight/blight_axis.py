from blight_sdf import Sculpt, ellipsoid


def build(pose="idle", seed=0):
    S = Sculpt((-3, -3, -0.1), (3, 3, 1.0), 0.03)
    S.add(ellipsoid((2.0, 0, 0.3), (0.3, 0.3, 0.3)), "glow", 0.0)       # +x
    S.add(ellipsoid((0, 2.0, 0.3), (0.3, 0.3, 0.3)), "vh_venom", 0.0)   # +y
    S.add(ellipsoid((0, 0, 0.3), (0.2, 0.2, 0.3)), "black", 0.0)       # origin
    return S, None
