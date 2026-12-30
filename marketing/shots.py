# Where everyone stands in each picture. Runs inside render.py.
if shot == "store":
    room_lights(2.2); haze((60, 50, 110), .3, .009)
    # Looking down the aisle between HORROR and SCI-FI. The copy repeats the player's exact pose.
    camera(P(-32.6, 4.2, -7), P(-20, 5.35, -7), 60, P(-24.5, 5, -9), 7)
    pose = dict(larm=(-68, 0, 10), rarm=(-28, 0, 14), lleg=25, rleg=-30, lean=6, prop=tape, hand="l")
    person(P(-24.6, 0, -9.3), -80, head=(0, 0, -4), look=(.09, 0), **pose)
    _, h, s = person(P(-17.6, 0, -4.6), -84, copy=True, head=(4, 0, -8), eye=2.6, **pose)
    s.data.energy = 900
    light("AREA", P(-31, 9, -11), P(-25, 4.5, -9), (255, 226, 190), 480, 2.5)
    light("AREA", P(-20, 8, -11), P(-25, 5, -9), (255, 50, 70), 700, 2)
    light("AREA", P(-25, 9.5, -2.5), P(-17.6, 4, -4.6), (190, 170, 255), 260, 2)
    light("AREA", P(-13, 9, -3), P(-17.6, 4.5, -4.6), (150, 80, 255), 1800, 2)
elif shot == "hotel":
    room_lights(5); haze((90, 60, 45), .3, .008, (255, 215, 190))
    camera(P(171.8, 7.8, -1.2), P(200, 2.2, .2), 58, P(188, 4, 0), 7)
    TORCH = 11000
    person(P(182.2, 0, 2.5), 90 + 18, larm=(20, 0, -8), rarm=(-72, 0, 6), lleg=-15, rleg=18, prop=torch, head=(0, 0, -4))
    light("AREA", P(175.5, 10.5, 0), P(180.4, 4.5, 2.5), (255, 225, 195), 520, 2)
    for x, z, a, b in ((189, -2.3, 28, 4), (197.5, .9, -28, 5), (208, -1.6, 28, 0)):
        _, h, s = person(P(x, 0, z), -90, copy=True, larm=(a, 0, 0), rarm=(-a, 0, 0), lleg=-a, rleg=a, head=(0, 0, b), eye=3); s.data.energy = 1000
        light("AREA", P(x + 3, 9.5, z), P(x, 4, z), (150, 110, 255), 420, 1.5)
elif shot in ("icon_you", "icon_copy"):
    you = shot == "icon_you"
    haze((30, 90, 130) if you else (90, 4, 14), .55, 0)
    camera((0, -9.5, 5.0), (0, 0, 4.86), 16.5)
    person((0, 0, 0), 0, copy=not you, eye=1.3)
    light("AREA", (-4, -7, 8), (0, 0, 4.6), (255, 236, 215) if you else (190, 130, 255), 650 if you else 900, 3)
    light("AREA", (-4 if you else 4, 3, 7), (0, 0, 4.6), (60, 220, 255) if you else (255, 30, 40), 900 if you else 1400, 2)
