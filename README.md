# Bharat Bus Simulator (भारत बस सिम्युलेटर)

**Godot 4.7.2** se bana **Android-optimized 3D Indian Bus Simulator** — real left-hand Indian highway driving (**NH-27: Lucknow Bus Adda → Jaipur Pink City ISBT**), **Sarkari Roadways** & **Volvo AC 9600** buses, **360° interior cabin with working side mirrors**, **intelligent overtaking Indian traffic**, **CC0 49-bone skeletal passengers**, **stair-to-seat boarding**, **Shree Ji Highway Dhaba break**, aur **Bharat Indian Fuel petrol pump** ke saath!

## Phase 2A Major Upgrades
- **Intelligent Anti-Clip Indian Traffic AI ([traffic_manager.gd](scripts/ai/traffic_manager.gd)):**
  - Exact diagonal yaw-aware bumper-to-bumper clearance + real `AnimatableBody3D` collision boxes on ALL highway vehicles and terminal AI buses (zero bumper-hugging / zero ghosting inside your bus!).
  - **Double-Lane Overtaking:** Fast vehicles check right-lane clearance, **blink right indicator**, smoothly pull into `-3.2`, overtake, and signal left to merge back!
  - **Impatience Honking & Headlight Flash:** Blocked vehicles stop safely behind your rear bumper, wait ~2.4 s, flash headlights & blast a **3D spatial traffic horn**!
  - **Wrong-Way Oncoming Avoidance:** Crossing into the oncoming `+X` carriageway causes oncoming vehicles to honk, flash headlights, hard-brake, and swerve onto the right shoulder!
- **Sculpted Rounded Buses, Vehicles & Working Side Mirrors ([mesh_shapes.gd](scripts/core/mesh_shapes.gd), [bus_builder.gd](scripts/bus/bus_builder.gd), [vehicle_mesh_factory.gd](scripts/ai/vehicle_mesh_factory.gd)):**
  - Rounded roof crowns, sloped Volvo nose, chrome bumper rails, wheel-arch flares, unobstructed single-face `QuadMesh` liveries & crisp legible route boards (`LUCKNOW - JAIPUR`), sculpted trucks (`HORN OK PLEASE` rear decal), sleek cars, autos, and motorcycles.
  - **Working Live Side Mirrors (`SubViewport`)** inside **Cabin 360°** (disabled outside cabin view for buttery Android FPS!).
  - **2nd Musical Indian Highway Horn (`♫`)** + **Headlight Dipper Flash (`DIP`)**.
- **Real CC0 49-Bone Skeletal NPCs & True Stair-to-Seat Boarding ([passenger_actor.gd](scripts/ai/passenger_actor.gd), [passenger_manager.gd](scripts/ai/passenger_manager.gd)):**
  - 6 real **Quaternius CC0** articulated human rigs (eyes, face, hair, hands, shoes) with custom `Skeleton3D` procedural **Walk, High-Knee Stair Climb, Wave, Sit, and Kulhad-Chai Sipping** animations!
  - **Zero Teleporting:** Walk to door → climb **Step 1 → Step 2 → Floor** → walk down **central aisle** → sit on exact seat! Reverse flow at **Shree Ji Highway Dhaba** & **Jaipur ISBT** (plus pre-populated locals already drinking chai at the dhaba!).
- **Upgraded Air-Suspension Physics ([bus_specs.gd](scripts/bus/bus_specs.gd), [bus_controller.gd](scripts/bus/bus_controller.gd)):**
  - Realistic **nose-dive torque on braking**, rear squat on acceleration, cornering body roll, anti-flip stabilization, and subtle cabin camera inertia!
- **Real Scanned 1k PBR Surfaces & CC0 Environment ([world_builder.gd](scripts/world/world_builder.gd), [roadside_props.gd](scripts/world/roadside_props.gd)):**
  - **Poly Haven CC0 1k PBR** (`diffuse + normal + roughness`) for asphalt, concrete, gravel/dirt, grass, and Jaipur sandstone (eliminating stripes & tiled dots!).
  - **Quaternius CC0** Neem trees, Palm trees, bushes & double highway streetlights + steel columns on all roadside shelters + dedicated front `QuadMesh` signage (zero cropped `"MITHAI"` / `"OW BUS"` / `"M CHAI"`!).

## APK Kaise Download Karein
1. GitHub par **Actions** tab kholo → latest **"Validate & Build Bharat Bus Simulator"** run par click karo.
2. **Artifacts** se **`bharat-bus-simulator-android-apk`** download karo.
3. Zip extract karke **`bharat_bus_simulator.apk`** Android phone par install karo!

## CC0 Asset Credits
- **3D Skeletal Characters, Trees, Bushes & Streetlights (CC0 1.0):** [Quaternius](https://quaternius.com/) via `trebeljahr/quaternius-showcase`.
- **1k PBR Ground/Road/Sandstone Textures (CC0 1.0):** [Poly Haven](https://polyhaven.com/) (`asphalt_02`, `concrete_floor_worn_001`, `gravel_road`, `grass_path_2`, `large_sandstone_blocks_01`).
- **Signs, Liveries & Procedural Audio:** Generated via `tools/generate_assets.py`.
