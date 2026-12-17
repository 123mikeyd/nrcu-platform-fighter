extends RefCounted


const NAMES = ["MainPlatform", "LeftPlatform", "RightPlatform", "TopPlatform"]
static func surfaces(id: String) -> Array:
    match id:
        "toy_room":

            return [[Vector3(0,-0.55,0),Vector3(24,1,5)]]
        "weaver":


            return [[Vector3(0,-0.5,0),Vector3(14,1,4)]]
        "street":
            # Rain Street owns its own collision (rain_street_match_stage.gd); the main floor is switched off there.
            return [[Vector3(0,-0.55,0),Vector3(24,1,5)]]
        "hall":
            # Music Hall: floor between the two side walls, a rafter bracketed to each wall (music_hall_stage.gd adds walls and truss)
            return [[Vector3(0,-0.55,0),Vector3(20,1,5)],
                [Vector3(-7.9,3.1,0),Vector3(4.2,0.4,3.4)],
                [Vector3(7.9,3.1,0),Vector3(4.2,0.4,3.4)]]
        "meadow":
            # Flower Meadow: the open field (office_field_stage.gd adds the crossing cloud)
            return [[Vector3(0,-0.55,0),Vector3(24,1,5)]]
        "sky":



            return [[Vector3(0,-0.55,0),Vector3(24,1,5)],
                [Vector3(-7,3.6,0),Vector3(6,0.4,3.8)],
                [Vector3(8,3.6,0),Vector3(4,0.4,3.4)]]
        _:
            return [[Vector3(0,-0.55,0),Vector3(18,1,5)],
                [Vector3(-5.2,3,0),Vector3(5,0.45,3.8)],
                [Vector3(5.2,3,0),Vector3(5,0.45,3.8)],
                [Vector3(0,6,0),Vector3(4.5,0.4,3.4)]]
