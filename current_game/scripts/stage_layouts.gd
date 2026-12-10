extends RefCounted


const NAMES = ["MainPlatform", "LeftPlatform", "RightPlatform", "TopPlatform"]
static func surfaces(id: String) -> Array:
    match id:
        "toy_room":

            return [[Vector3(0,-0.55,0),Vector3(24,1,5)]]
        "weaver":


            return [[Vector3(0,-0.5,0),Vector3(14,1,4)]]
        "sky":



            return [[Vector3(0,-0.55,0),Vector3(24,1,5)],
                [Vector3(-7,3.6,0),Vector3(6,0.4,3.8)],
                [Vector3(8,3.6,0),Vector3(4,0.4,3.4)]]
        _:
            return [[Vector3(0,-0.55,0),Vector3(18,1,5)],
                [Vector3(-5.2,3,0),Vector3(5,0.45,3.8)],
                [Vector3(5.2,3,0),Vector3(5,0.45,3.8)],
                [Vector3(0,6,0),Vector3(4.5,0.4,3.4)]]
