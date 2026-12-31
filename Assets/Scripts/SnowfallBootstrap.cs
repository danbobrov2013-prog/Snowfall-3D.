using UnityEngine;
using UnityEngine.UI;
using UnityEngine.EventSystems;

public sealed class SnowfallBootstrap : MonoBehaviour
{
    public static SnowfallBootstrap Instance { get; private set; }
    private const int CrystalsRequired = 5;
    private const int BonusSnowflakesRequired = 3;
    private int crystalsFound;
    private int snowflakesFound;
    private bool bonusRewardCreated;
    private Light cabinLight;
    private Transform cabinDoorPivot;
    private ParticleSystem chimneySmoke;
    private SnowfallCabinInteraction cabinInteraction;
    private Button cabinActionButton;
    private Text cabinActionButtonText;
    private SnowfallPlayerController player;
    private SnowfallMobileControls mobileControls;
    private SnowfallCameraFollow cameraFollow;
    private SnowfallWeatherController weatherController;
    private Light winterSun;
    private Text weatherText;
    private float weatherLabelTimer;
    private ParticleSystem snowfall;
    private GameObject menuPanel;
    private GameObject hudPanel;
    private Text hintText;
    private Material snowMaterial, darkPineMaterial, lightPineMaterial, woodMaterial;
    private Mesh coneMesh;
    private bool gameStarted;
    private bool isPaused;
    private SnowfallAudioManager audioManager;
    private GameObject pausePanel;
    private Text soundButtonText;
    private Text qualityButtonText;
    private Text compassText;
    private Text crystalCountText;
    private Text snowflakeCountText;
    private Text sprintButtonText;
    private Text staminaText;
    private float staminaHudTimer;
    private bool sprintEnabled;
    private readonly Vector3[] crystalLocations =
    {
        new Vector3(-19f, 1.1f, -9f),
        new Vector3(-31f, 1.1f, 15f),
        new Vector3(4f, 1.1f, 29f),
        new Vector3(31f, 1.1f, 2f),
        new Vector3(22f, 1.1f, -24f)
    };

    private readonly Vector3[] bonusSnowflakeLocations =
    {
        new Vector3(-39f, 1.25f, -27f),
        new Vector3(40f, 1.25f, -18f),
        new Vector3(-36f, 1.25f, 36f)
    };

    private void Awake()
    {
        Instance = this;
        crystalsFound = SnowfallProgress.CountCollected(CrystalsRequired);
        snowflakesFound = SnowfallProgress.CountSnowflakes(BonusSnowflakesRequired);
        audioManager = gameObject.AddComponent<SnowfallAudioManager>();
        int savedQuality = SnowfallProgress.SavedQuality;
        if (savedQuality >= 0 && savedQuality < QualitySettings.names.Length)
            QualitySettings.SetQualityLevel(savedQuality, true);
        Application.targetFrameRate = 60;
        Screen.orientation = ScreenOrientation.LandscapeLeft;
        Screen.autorotateToPortrait = false;
        Screen.autorotateToPortraitUpsideDown = false;
        Random.InitState(20261231);
        CreateMaterials();
        CreateEnvironment();
        CreatePlayer();
        CreateInterface();
        UpdateQuestLabel();
        ApplyQuestRewardIfComplete();
        ApplyBonusRewardIfComplete();
    }

    private void Update()
    {
        if (gameStarted && Input.GetKeyDown(KeyCode.Escape))
        {
            if (isPaused) ResumeGame();
            else PauseGame();
        }

        if (gameStarted && !isPaused && snowfall != null && player != null)
        {
            snowfall.transform.position = player.transform.position + Vector3.up * 13f;
            UpdateCompass();
            UpdateStaminaHud();

            if (weatherText != null && weatherController != null)
            {
                weatherLabelTimer -= Time.deltaTime;
                if (weatherLabelTimer <= 0f)
                {
                    weatherText.text = weatherController.StatusLabel;
                    weatherLabelTimer = 0.5f;
                }
            }
        }
    }

    private void CreateMaterials()
    {
        snowMaterial = MakeMaterial(new Color(0.82f, 0.91f, 0.98f), 0.08f);
        darkPineMaterial = MakeMaterial(new Color(0.035f, 0.18f, 0.20f), 0.12f);
        lightPineMaterial = MakeMaterial(new Color(0.12f, 0.34f, 0.33f), 0.1f);
        woodMaterial = MakeMaterial(new Color(0.28f, 0.16f, 0.10f), 0.12f);
        coneMesh = BuildConeMesh();
    }

    private Material MakeMaterial(Color color, float smoothness)
    {
        Shader shader = Shader.Find("Standard");
        if (shader == null) shader = Shader.Find("Universal Render Pipeline/Lit");
        Material material = new Material(shader);
        material.color = color;
        if (material.HasProperty("_Glossiness")) material.SetFloat("_Glossiness", smoothness);
        return material;
    }

    private void CreateEnvironment()
    {
        Camera camera = Camera.main;
        if (camera == null)
        {
            GameObject cameraObject = new GameObject("Main Camera");
            cameraObject.tag = "MainCamera";
            camera = cameraObject.AddComponent<Camera>();
        }
        camera.clearFlags = CameraClearFlags.SolidColor;
        camera.backgroundColor = new Color(0.48f, 0.70f, 0.84f);
        camera.fieldOfView = 62f;
        camera.nearClipPlane = 0.1f;
        camera.farClipPlane = 220f;

        GameObject lightObject = new GameObject("Winter Sun");
        Light sun = lightObject.AddComponent<Light>();
        winterSun = sun;
        sun.type = LightType.Directional;
        sun.intensity = 1.15f;
        sun.color = new Color(0.82f, 0.91f, 1f);
        lightObject.transform.rotation = Quaternion.Euler(38f, -32f, 0f);
        RenderSettings.ambientLight = new Color(0.58f, 0.68f, 0.77f);

        GameObject ground = GameObject.CreatePrimitive(PrimitiveType.Plane);
        ground.name = "Snowfield";
        ground.transform.localScale = new Vector3(12f, 1f, 12f);
        ground.GetComponent<Renderer>().sharedMaterial = snowMaterial;

        CreateDistantMountains();
        CreateSnowDrifts();
        CreateForest();
        CreateCabin(new Vector3(13f, 0f, 13f));
        CreateFrozenPond(new Vector3(-13f, 0.025f, 12f));
        CreateCrystals();
        CreateBonusSnowflakes();
        CreateSnowfall();

        weatherController = gameObject.AddComponent<SnowfallWeatherController>();
        weatherController.Initialize(snowfall, winterSun, camera);
    }

    private void CreateDistantMountains()
    {
        Material mountainMaterial = MakeMaterial(new Color(0.52f, 0.68f, 0.78f), 0.05f);
        Material peakMaterial = MakeMaterial(new Color(0.91f, 0.96f, 1f), 0.04f);
        for (int i = 0; i < 13; i++)
        {
            float angle = i * Mathf.PI * 2f / 13f;
            float distance = Random.Range(62f, 78f);
            float height = Random.Range(18f, 34f);
            Vector3 position = new Vector3(Mathf.Cos(angle) * distance, height * 0.36f - 2f, Mathf.Sin(angle) * distance);
            GameObject mountain = CreateVisual(PrimitiveType.Sphere, "Snow Mountain", position,
                new Vector3(Random.Range(15f, 23f), height, Random.Range(15f, 23f)), mountainMaterial);
            mountain.transform.rotation = Quaternion.Euler(0f, Random.Range(0f, 360f), Random.Range(-8f, 8f));
            CreateVisual(PrimitiveType.Sphere, "Snow Peak", position + Vector3.up * height * 0.48f,
                new Vector3(8f, height * 0.42f, 8f), peakMaterial);
        }
    }

    private void CreateSnowDrifts()
    {
        for (int i = 0; i < 32; i++)
        {
            Vector3 position = new Vector3(Random.Range(-48f, 48f), -0.45f, Random.Range(-48f, 48f));
            if (new Vector2(position.x, position.z).magnitude < 8f) continue;
            GameObject drift = CreateVisual(PrimitiveType.Sphere, "Soft Snow Drift", position,
                new Vector3(Random.Range(4f, 10f), Random.Range(0.5f, 1.5f), Random.Range(3f, 8f)), snowMaterial);
            drift.transform.rotation = Quaternion.Euler(0f, Random.Range(0f, 360f), 0f);
        }
    }

    private void CreateForest()
    {
        for (int i = 0; i < 82; i++)
        {
            Vector2 point = Random.insideUnitCircle * 49f;
            if (point.magnitude < 10f || Vector2.Distance(point, new Vector2(13f, 13f)) < 8f) continue;
            CreatePine(new Vector3(point.x, 0f, point.y), Random.Range(0.75f, 1.45f));
        }
    }

    private void CreatePine(Vector3 position, float scale)
    {
        GameObject tree = new GameObject("Snow Pine");
        tree.transform.position = position;
        tree.transform.localScale = Vector3.one * scale;
        GameObject trunk = GameObject.CreatePrimitive(PrimitiveType.Cylinder);
        trunk.name = "Trunk";
        trunk.transform.SetParent(tree.transform, false);
        trunk.transform.localPosition = new Vector3(0f, 1f, 0f);
        trunk.transform.localScale = new Vector3(0.23f, 1.05f, 0.23f);
        trunk.GetComponent<Renderer>().sharedMaterial = woodMaterial;
        AddCone(tree.transform, new Vector3(0f, 2.15f, 0f), new Vector3(1.65f, 2.25f, 1.65f), darkPineMaterial);
        AddCone(tree.transform, new Vector3(0f, 3.05f, 0f), new Vector3(1.35f, 1.95f, 1.35f), lightPineMaterial);
        AddCone(tree.transform, new Vector3(0f, 3.85f, 0f), new Vector3(1.05f, 1.75f, 1.05f), snowMaterial);
    }

    private void AddCone(Transform parent, Vector3 localPosition, Vector3 localScale, Material material)
    {
        GameObject cone = new GameObject("Pine Branches");
        cone.transform.SetParent(parent, false);
        cone.transform.localPosition = localPosition;
        cone.transform.localScale = localScale;
        cone.AddComponent<MeshFilter>().sharedMesh = coneMesh;
        cone.AddComponent<MeshRenderer>().sharedMaterial = material;
    }

    private Mesh BuildConeMesh()
    {
        const int sides = 9;
        Vector3[] vertices = new Vector3[sides + 1];
        int[] triangles = new int[sides * 6];
        vertices[0] = new Vector3(0f, 1f, 0f);
        for (int i = 0; i < sides; i++)
        {
            float angle = i * Mathf.PI * 2f / sides;
            vertices[i + 1] = new Vector3(Mathf.Cos(angle), -1f, Mathf.Sin(angle));
            int next = (i + 1) % sides + 1;
            int index = i * 6;
            triangles[index] = 0; triangles[index + 1] = next; triangles[index + 2] = i + 1;
            triangles[index + 3] = 1; triangles[index + 4] = i + 1; triangles[index + 5] = next;
        }
        Mesh mesh = new Mesh();
        mesh.name = "Low Poly Pine Cone";
        mesh.vertices = vertices;
        mesh.triangles = triangles;
        mesh.RecalculateNormals();
        mesh.RecalculateBounds();
        return mesh;
    }

    private void CreateCabin(Vector3 position)
    {
        GameObject cabin = new GameObject("Warm Winter Cabin");
        cabin.transform.position = position;
        GameObject body = GameObject.CreatePrimitive(PrimitiveType.Cube);
        body.name = "Wooden Cabin";
        body.transform.SetParent(cabin.transform, false);
        body.transform.localPosition = new Vector3(0f, 1.45f, 0f);
        body.transform.localScale = new Vector3(4.8f, 2.9f, 4f);
        body.GetComponent<Renderer>().sharedMaterial = woodMaterial;

        Material roofMaterial = MakeMaterial(new Color(0.12f, 0.22f, 0.29f), 0.08f);
        CreateRoofPiece(cabin.transform, new Vector3(-1.15f, 3.05f, 0f), -32f, roofMaterial);
        CreateRoofPiece(cabin.transform, new Vector3(1.15f, 3.05f, 0f), 32f, roofMaterial);

        Material windowMaterial = MakeMaterial(new Color(1f, 0.72f, 0.34f), 0.45f);
        CreateVisual(PrimitiveType.Cube, "Warm Window", position + new Vector3(-1.2f, 1.8f, -2.04f),
            new Vector3(0.9f, 0.9f, 0.08f), windowMaterial);
        CreateVisual(PrimitiveType.Cube, "Warm Window", position + new Vector3(1.2f, 1.8f, -2.04f),
            new Vector3(0.9f, 0.9f, 0.08f), windowMaterial);
        GameObject doorPivotObject = new GameObject("Cabin Door Hinge");
        doorPivotObject.transform.SetParent(cabin.transform, false);
        doorPivotObject.transform.localPosition = new Vector3(-0.425f, 0f, -2.04f);
        cabinDoorPivot = doorPivotObject.transform;

        GameObject door = GameObject.CreatePrimitive(PrimitiveType.Cube);
        door.name = "Cabin Door";
        door.transform.SetParent(cabinDoorPivot, false);
        door.transform.localPosition = new Vector3(0.425f, 0.95f, 0f);
        door.transform.localScale = new Vector3(0.85f, 1.9f, 0.12f);
        door.GetComponent<Renderer>().sharedMaterial = MakeMaterial(new Color(0.14f, 0.09f, 0.07f), 0.1f);

        Material handleMaterial = MakeMaterial(new Color(0.92f, 0.67f, 0.28f), 0.72f);
        GameObject doorHandle = GameObject.CreatePrimitive(PrimitiveType.Sphere);
        doorHandle.name = "Brass Door Handle";
        doorHandle.transform.SetParent(door.transform, false);
        doorHandle.transform.localPosition = new Vector3(0.29f, 0f, -0.085f);
        doorHandle.transform.localScale = new Vector3(0.11f, 0.11f, 0.07f);
        doorHandle.GetComponent<Renderer>().sharedMaterial = handleMaterial;
        Destroy(doorHandle.GetComponent<Collider>());

        GameObject chimney = GameObject.CreatePrimitive(PrimitiveType.Cylinder);
        chimney.name = "Stone Chimney";
        chimney.transform.SetParent(cabin.transform, false);
        chimney.transform.localPosition = new Vector3(1.38f, 3.55f, 1.25f);
        chimney.transform.localScale = new Vector3(0.48f, 0.58f, 0.48f);
        chimney.GetComponent<Renderer>().sharedMaterial = MakeMaterial(new Color(0.25f, 0.31f, 0.34f), 0.08f);
        GameObject chimneyCap = GameObject.CreatePrimitive(PrimitiveType.Cube);
        chimneyCap.name = "Chimney Cap";
        chimneyCap.transform.SetParent(chimney.transform, false);
        chimneyCap.transform.localPosition = new Vector3(0f, 0.8f, 0f);
        chimneyCap.transform.localScale = new Vector3(1.35f, 0.12f, 1.35f);
        chimneyCap.GetComponent<Renderer>().sharedMaterial = chimney.GetComponent<Renderer>().sharedMaterial;
        Destroy(chimney.GetComponent<Collider>());
        Destroy(chimneyCap.GetComponent<Collider>());

        GameObject smokeObject = new GameObject("Cabin Chimney Smoke");
        smokeObject.transform.SetParent(cabin.transform, false);
        smokeObject.transform.localPosition = new Vector3(1.38f, 4.15f, 1.25f);
        chimneySmoke = smokeObject.AddComponent<ParticleSystem>();
        ParticleSystem.MainModule smokeMain = chimneySmoke.main;
        smokeMain.loop = true;
        smokeMain.startLifetime = new ParticleSystem.MinMaxCurve(2.4f, 3.8f);
        smokeMain.startSpeed = new ParticleSystem.MinMaxCurve(0.35f, 0.7f);
        smokeMain.startSize = new ParticleSystem.MinMaxCurve(0.18f, 0.42f);
        smokeMain.startColor = new Color(0.82f, 0.89f, 0.93f, 0.34f);
        smokeMain.maxParticles = 48;
        smokeMain.simulationSpace = ParticleSystemSimulationSpace.Local;
        ParticleSystem.EmissionModule smokeEmission = chimneySmoke.emission;
        smokeEmission.rateOverTime = 5f;
        ParticleSystem.ShapeModule smokeShape = chimneySmoke.shape;
        smokeShape.shapeType = ParticleSystemShapeType.Sphere;
        smokeShape.radius = 0.12f;
        ParticleSystem.VelocityOverLifetimeModule smokeVelocity = chimneySmoke.velocityOverLifetime;
        smokeVelocity.enabled = true;
        smokeVelocity.y = new ParticleSystem.MinMaxCurve(0.35f, 0.7f);
        smokeVelocity.x = new ParticleSystem.MinMaxCurve(-0.08f, 0.08f);
        ParticleSystem.ColorOverLifetimeModule smokeColor = chimneySmoke.colorOverLifetime;
        smokeColor.enabled = true;
        Gradient smokeGradient = new Gradient();
        smokeGradient.SetKeys(
            new[]
            {
                new GradientColorKey(new Color(0.82f, 0.89f, 0.93f), 0f),
                new GradientColorKey(new Color(0.72f, 0.81f, 0.87f), 1f)
            },
            new[]
            {
                new GradientAlphaKey(0f, 0f),
                new GradientAlphaKey(0.34f, 0.18f),
                new GradientAlphaKey(0.18f, 0.72f),
                new GradientAlphaKey(0f, 1f)
            });
        smokeColor.color = smokeGradient;
        chimneySmoke.Play();

        GameObject lamp = new GameObject("Cabin Lantern");
        lamp.transform.position = position + new Vector3(0f, 2.25f, -2.55f);
        Light glow = lamp.AddComponent<Light>();
        glow.type = LightType.Point;
        glow.color = new Color(1f, 0.62f, 0.28f);
        glow.intensity = 2.2f;
        glow.range = 8f;
        cabinLight = glow;
    }

    private void CreateRoofPiece(Transform parent, Vector3 localPosition, float angle, Material material)
    {
        GameObject piece = GameObject.CreatePrimitive(PrimitiveType.Cube);
        piece.name = "Snowy Roof";
        piece.transform.SetParent(parent, false);
        piece.transform.localPosition = localPosition;
        piece.transform.localRotation = Quaternion.Euler(0f, 0f, angle);
        piece.transform.localScale = new Vector3(2.85f, 0.28f, 4.65f);
        piece.GetComponent<Renderer>().sharedMaterial = material;
    }

    private void CreateFrozenPond(Vector3 position)
    {
        Material iceMaterial = MakeMaterial(new Color(0.38f, 0.73f, 0.83f), 0.82f);
        GameObject pond = CreateVisual(PrimitiveType.Cylinder, "Frozen Pond", position,
            new Vector3(8f, 0.08f, 5.2f), iceMaterial);
        pond.transform.rotation = Quaternion.Euler(0f, -18f, 0f);
        CreateVisual(PrimitiveType.Sphere, "Snowy Pond Edge", position + new Vector3(0f, 0.02f, 2.2f),
            new Vector3(8.5f, 0.22f, 1.1f), snowMaterial);
    }

    private void CreateCrystals()
    {
        Material crystalMaterial = MakeMaterial(new Color(0.34f, 0.88f, 1f), 0.82f);
        if (crystalMaterial.HasProperty("_EmissionColor"))
        {
            crystalMaterial.EnableKeyword("_EMISSION");
            crystalMaterial.SetColor("_EmissionColor", new Color(0.18f, 0.72f, 1f) * 1.8f);
        }

        Vector3[] locations =
        {
            new Vector3(-19f, 1.1f, -9f),
            new Vector3(-31f, 1.1f, 15f),
            new Vector3(4f, 1.1f, 29f),
            new Vector3(31f, 1.1f, 2f),
            new Vector3(22f, 1.1f, -24f)
        };

        for (int i = 0; i < locations.Length; i++)
        {
            if (SnowfallProgress.IsCrystalCollected(i)) continue;
            GameObject crystal = CreateVisual(PrimitiveType.Sphere, "Ice Crystal " + (i + 1),
                locations[i], new Vector3(0.62f, 0.9f, 0.62f), crystalMaterial);
            SphereCollider trigger = crystal.AddComponent<SphereCollider>();
            trigger.isTrigger = true;
            trigger.radius = 1.25f;
            Rigidbody body = crystal.AddComponent<Rigidbody>();
            body.isKinematic = true;
            body.useGravity = false;
            SnowfallCollectible collectible = crystal.AddComponent<SnowfallCollectible>();
            collectible.Initialize(i);
        }
    }

    private void CreateBonusSnowflakes()
    {
        Material flakeMaterial = MakeMaterial(new Color(0.60f, 0.94f, 1f), 0.86f);
        if (flakeMaterial.HasProperty("_EmissionColor"))
        {
            flakeMaterial.EnableKeyword("_EMISSION");
            flakeMaterial.SetColor("_EmissionColor", new Color(0.25f, 0.84f, 1f) * 2.2f);
        }

        for (int i = 0; i < bonusSnowflakeLocations.Length; i++)
        {
            if (SnowfallProgress.IsSnowflakeCollected(i)) continue;
            GameObject snowflake = new GameObject("Bonus Snowflake " + (i + 1));
            snowflake.transform.position = bonusSnowflakeLocations[i];

            SphereCollider trigger = snowflake.AddComponent<SphereCollider>();
            trigger.isTrigger = true;
            trigger.radius = 1.05f;
            Rigidbody body = snowflake.AddComponent<Rigidbody>();
            body.isKinematic = true;
            body.useGravity = false;

            for (int arm = 0; arm < 3; arm++)
            {
                float angle = arm * 60f;
                CreateSnowflakePiece(snowflake.transform, Vector3.zero, angle,
                    new Vector3(0.13f, 1.12f, 0.13f), flakeMaterial);
                CreateSnowflakePiece(snowflake.transform, new Vector3(0f, 0.29f, 0f),
                    angle + 42f, new Vector3(0.075f, 0.36f, 0.075f), flakeMaterial);
                CreateSnowflakePiece(snowflake.transform, new Vector3(0f, -0.29f, 0f),
                    angle - 42f, new Vector3(0.075f, 0.36f, 0.075f), flakeMaterial);
            }

            GameObject center = GameObject.CreatePrimitive(PrimitiveType.Sphere);
            center.name = "Snowflake Center";
            center.transform.SetParent(snowflake.transform, false);
            center.transform.localScale = new Vector3(0.27f, 0.27f, 0.27f);
            center.GetComponent<Renderer>().sharedMaterial = flakeMaterial;
            Destroy(center.GetComponent<Collider>());
            snowflake.AddComponent<SnowfallBonusSnowflake>().Initialize(i);
        }
    }

    private void CreateSnowflakePiece(Transform parent, Vector3 localPosition,
        float angle, Vector3 localScale, Material material)
    {
        GameObject piece = GameObject.CreatePrimitive(PrimitiveType.Cube);
        piece.name = "Snowflake Arm";
        piece.transform.SetParent(parent, false);
        piece.transform.localPosition = localPosition;
        piece.transform.localRotation = Quaternion.Euler(0f, 0f, angle);
        piece.transform.localScale = localScale;
        piece.GetComponent<Renderer>().sharedMaterial = material;
        Destroy(piece.GetComponent<Collider>());
    }

    private void CreateSnowfall()
    {
        GameObject snowObject = new GameObject("Falling Snow");
        snowObject.transform.position = new Vector3(0f, 13f, 0f);
        snowfall = snowObject.AddComponent<ParticleSystem>();
        ParticleSystem.MainModule main = snowfall.main;
        main.loop = true; main.startLifetime = 8f;
        main.startSpeed = new ParticleSystem.MinMaxCurve(0.8f, 1.8f);
        main.startSize = new ParticleSystem.MinMaxCurve(0.045f, 0.11f);
        main.startColor = new Color(1f, 1f, 1f, 0.9f);
        main.maxParticles = 1900;
        main.simulationSpace = ParticleSystemSimulationSpace.World;
        ParticleSystem.EmissionModule emission = snowfall.emission;
        emission.rateOverTime = 120f;
        ParticleSystem.ShapeModule shape = snowfall.shape;
        shape.shapeType = ParticleSystemShapeType.Box;
        shape.scale = new Vector3(55f, 13f, 55f);
        ParticleSystem.VelocityOverLifetimeModule velocity = snowfall.velocityOverLifetime;
        velocity.enabled = true;
        velocity.x = new ParticleSystem.MinMaxCurve(-0.25f, 0.25f);
        velocity.y = new ParticleSystem.MinMaxCurve(-0.7f, -1.3f);
        snowfall.Play();
    }

    private void CreatePlayer()
    {
        GameObject playerObject = new GameObject("Snow Explorer");
        playerObject.transform.position = new Vector3(0f, 0.1f, -2f);
        CharacterController character = playerObject.AddComponent<CharacterController>();
        character.height = 1.85f; character.radius = 0.37f;
        character.center = new Vector3(0f, 0.93f, 0f);
        character.slopeLimit = 48f; character.stepOffset = 0.32f;

        Material coat = MakeMaterial(new Color(0.15f, 0.34f, 0.64f), 0.18f);
        Material scarf = MakeMaterial(new Color(0.84f, 0.24f, 0.18f), 0.12f);
        Material skin = MakeMaterial(new Color(0.82f, 0.62f, 0.47f), 0.08f);
        CreatePlayerPart(playerObject.transform, PrimitiveType.Capsule, "Winter Jacket",
            new Vector3(0f, 0.92f, 0f), new Vector3(0.72f, 0.9f, 0.52f), coat);
        CreatePlayerPart(playerObject.transform, PrimitiveType.Sphere, "Head",
            new Vector3(0f, 1.66f, 0f), new Vector3(0.46f, 0.46f, 0.46f), skin);
        CreatePlayerPart(playerObject.transform, PrimitiveType.Sphere, "Blue Winter Hat",
            new Vector3(0f, 1.89f, 0f), new Vector3(0.49f, 0.2f, 0.49f), coat);
        CreatePlayerPart(playerObject.transform, PrimitiveType.Cube, "Red Scarf",
            new Vector3(0f, 1.32f, 0.23f), new Vector3(0.59f, 0.16f, 0.14f), scarf);

        GameObject leftArm = CreatePlayerPart(playerObject.transform, PrimitiveType.Capsule, "Left Sleeve",
            new Vector3(-0.48f, 1.00f, 0f), new Vector3(0.22f, 0.48f, 0.22f), coat);
        GameObject rightArm = CreatePlayerPart(playerObject.transform, PrimitiveType.Capsule, "Right Sleeve",
            new Vector3(0.48f, 1.00f, 0f), new Vector3(0.22f, 0.48f, 0.22f), coat);
        GameObject leftLeg = CreatePlayerPart(playerObject.transform, PrimitiveType.Capsule, "Left Trouser Leg",
            new Vector3(-0.20f, 0.30f, 0f), new Vector3(0.25f, 0.43f, 0.26f), darkPineMaterial);
        GameObject rightLeg = CreatePlayerPart(playerObject.transform, PrimitiveType.Capsule, "Right Trouser Leg",
            new Vector3(0.20f, 0.30f, 0f), new Vector3(0.25f, 0.43f, 0.26f), darkPineMaterial);

        SnowfallPlayerAnimation animation = playerObject.AddComponent<SnowfallPlayerAnimation>();
        animation.Configure(leftArm.transform, rightArm.transform, leftLeg.transform, rightLeg.transform);
        player = playerObject.AddComponent<SnowfallPlayerController>();
        Camera.main.transform.position = new Vector3(0f, 6.5f, -10f);
        cameraFollow = Camera.main.gameObject.AddComponent<SnowfallCameraFollow>();
        cameraFollow.Target = playerObject.transform;
        cameraFollow.SnapImmediately();
    }

    private GameObject CreatePlayerPart(Transform parent, PrimitiveType type, string objectName,
        Vector3 localPosition, Vector3 localScale, Material material)
    {
        GameObject part = GameObject.CreatePrimitive(type);
        part.name = objectName; part.transform.SetParent(parent, false);
        part.transform.localPosition = localPosition; part.transform.localScale = localScale;
        part.GetComponent<Renderer>().sharedMaterial = material;
        Collider collider = part.GetComponent<Collider>();
        if (collider != null) Destroy(collider);
        return part;
    }

    private GameObject CreateVisual(PrimitiveType type, string objectName,
        Vector3 position, Vector3 scale, Material material)
    {
        GameObject item = GameObject.CreatePrimitive(type);
        item.name = objectName; item.transform.position = position; item.transform.localScale = scale;
        Renderer renderer = item.GetComponent<Renderer>();
        if (renderer != null) renderer.sharedMaterial = material;
        Collider collider = item.GetComponent<Collider>();
        if (collider != null) Destroy(collider);
        return item;
    }

    private void CreateInterface()
    {
        if (EventSystem.current == null)
        {
            GameObject eventSystem = new GameObject("EventSystem");
            eventSystem.AddComponent<EventSystem>();
            eventSystem.AddComponent<StandaloneInputModule>();
        }

        GameObject canvasObject = new GameObject("Snowfall UI");
        canvasObject.AddComponent<Canvas>().renderMode = RenderMode.ScreenSpaceOverlay;
        canvasObject.AddComponent<GraphicRaycaster>();
        CanvasScaler scaler = canvasObject.AddComponent<CanvasScaler>();
        scaler.uiScaleMode = CanvasScaler.ScaleMode.ScaleWithScreenSize;
        scaler.referenceResolution = new Vector2(1920f, 1080f);
        scaler.matchWidthOrHeight = 0.5f;

        menuPanel = CreatePanel("Main Menu", canvasObject.transform, new Color(0.025f, 0.075f, 0.12f, 0.58f));
        CreateLabel(menuPanel.transform, "SNOWFALL 3D", 92, Color.white, TextAnchor.MiddleCenter,
            new Vector2(0.5f, 0.72f), Vector2.zero, new Vector2(1200f, 160f), FontStyle.Bold);
        CreateLabel(menuPanel.transform, "ТИШИНА ЗИМНЕГО ЛЕСА ЖДЁТ ТЕБЯ", 31,
            new Color(0.83f, 0.93f, 1f), TextAnchor.MiddleCenter,
            new Vector2(0.5f, 0.60f), Vector2.zero, new Vector2(1000f, 70f), FontStyle.Normal);
        Button startButton = CreateButton(menuPanel.transform, "НАЧАТЬ ПУТЕШЕСТВИЕ",
            new Vector2(0.5f, 0.43f), new Vector2(500f, 105f));
        startButton.onClick.AddListener(StartGame);
        CreateLabel(menuPanel.transform, "3D WINTER EXPLORATION  •  ANDROID", 22,
            new Color(0.72f, 0.84f, 0.91f), TextAnchor.MiddleCenter,
            new Vector2(0.5f, 0.22f), Vector2.zero, new Vector2(900f, 55f), FontStyle.Normal);

        hudPanel = CreatePanel("Game HUD", canvasObject.transform, new Color(0f, 0f, 0f, 0f));
        hudPanel.GetComponent<Image>().raycastTarget = false;
        GameObject joystick = CreatePanel("Virtual Joystick", hudPanel.transform, new Color(0.08f, 0.18f, 0.27f, 0.48f));
        SetRect(joystick.GetComponent<RectTransform>(), Vector2.zero, Vector2.zero,
            new Vector2(185f, 165f), new Vector2(255f, 255f));
        joystick.GetComponent<Image>().raycastTarget = true;
        GameObject knob = CreatePanel("Joystick Handle", joystick.transform, new Color(0.84f, 0.94f, 1f, 0.78f));
        SetRect(knob.GetComponent<RectTransform>(), new Vector2(0.5f, 0.5f), new Vector2(0.5f, 0.5f),
            Vector2.zero, new Vector2(105f, 105f));
        mobileControls = joystick.AddComponent<SnowfallMobileControls>();
        mobileControls.Handle = knob.GetComponent<RectTransform>();

        GameObject lookArea = CreatePanel("Camera Look Area", hudPanel.transform, new Color(0f, 0f, 0f, 0f));
        RectTransform lookRect = lookArea.GetComponent<RectTransform>();
        lookRect.anchorMin = new Vector2(0.5f, 0f);
        lookRect.anchorMax = Vector2.one;
        lookRect.offsetMin = Vector2.zero;
        lookRect.offsetMax = Vector2.zero;
        Image lookImage = lookArea.GetComponent<Image>();
        lookImage.color = new Color(0f, 0f, 0f, 0.001f);
        lookImage.raycastTarget = true;
        SnowfallCameraTouchLook touchLook = lookArea.AddComponent<SnowfallCameraTouchLook>();
        touchLook.TargetCamera = cameraFollow;

        Button jumpButton = CreateButton(hudPanel.transform, "ПРЫЖОК",
            new Vector2(1f, 0f), new Vector2(175f, 145f), new Vector2(-190f, 150f));
        jumpButton.onClick.AddListener(() => player.Jump());
        hintText = CreateLabel(hudPanel.transform, "Найди хижину у леса", 26,
            Color.white, TextAnchor.MiddleCenter, new Vector2(0.5f, 1f),
            new Vector2(0f, -42f), new Vector2(760f, 70f), FontStyle.Bold);
        CreateLabel(hudPanel.transform, "СЛЕВА — ДВИЖЕНИЕ • СПРАВА — ОБЗОР", 18,
            new Color(0.86f, 0.94f, 1f, 0.85f), TextAnchor.MiddleLeft,
            Vector2.zero, new Vector2(45f, 24f), new Vector2(520f, 42f), FontStyle.Normal);
        hintText.text = "Собери 5 ледяных кристаллов";
        compassText = CreateLabel(hudPanel.transform, "КОМПАС", 23,
            new Color(0.86f, 0.96f, 1f), TextAnchor.MiddleCenter,
            new Vector2(0.5f, 1f), new Vector2(0f, -112f), new Vector2(620f, 58f), FontStyle.Bold);
        weatherText = CreateLabel(hudPanel.transform, "ТИХИЙ СНЕГОПАД", 20,
            new Color(0.85f, 0.94f, 1f), TextAnchor.MiddleRight,
            new Vector2(1f, 1f), new Vector2(-330f, -155f), new Vector2(500f, 50f), FontStyle.Bold);
        crystalCountText = CreateLabel(hudPanel.transform, "КРИСТАЛЛЫ 0/5", 23,
            Color.white, TextAnchor.MiddleLeft, new Vector2(0f, 1f),
            new Vector2(45f, -75f), new Vector2(420f, 58f), FontStyle.Bold);
        snowflakeCountText = CreateLabel(hudPanel.transform, "СНЕЖИНКИ 0/3 • БОНУС", 20,
            new Color(0.70f, 0.91f, 1f), TextAnchor.MiddleLeft, new Vector2(0f, 1f),
            new Vector2(45f, -128f), new Vector2(470f, 48f), FontStyle.Bold);
        Button sprintButton = CreateButton(hudPanel.transform, "БЕГ: ВЫКЛ",
            new Vector2(1f, 0f), new Vector2(190f, 88f), new Vector2(-190f, 315f));
        sprintButtonText = sprintButton.GetComponentInChildren<Text>();
        sprintButton.onClick.AddListener(ToggleSprint);
        staminaText = CreateLabel(hudPanel.transform, "ВЫНОСЛИВОСТЬ 100%", 19,
            new Color(0.72f, 0.92f, 1f), TextAnchor.MiddleRight,
            new Vector2(1f, 0f), new Vector2(-390f, 335f), new Vector2(390f, 48f), FontStyle.Bold);

        cabinActionButton = CreateButton(hudPanel.transform, "ОТКРЫТЬ ДВЕРЬ",
            new Vector2(1f, 1f), new Vector2(270f, 86f), new Vector2(-175f, -245f));
        cabinActionButtonText = cabinActionButton.GetComponentInChildren<Text>();
        cabinActionButton.gameObject.SetActive(false);
        cabinInteraction = gameObject.AddComponent<SnowfallCabinInteraction>();
        cabinInteraction.Initialize(player.transform, cabinDoorPivot, cabinLight,
            cabinActionButton, cabinActionButtonText);

        Button pauseButton = CreateButton(hudPanel.transform, "ПАУЗА",
            new Vector2(1f, 1f), new Vector2(190f, 82f), new Vector2(-135f, -85f));
        pauseButton.onClick.AddListener(PauseGame);

        pausePanel = CreatePanel("Pause and Settings", canvasObject.transform, new Color(0.015f, 0.045f, 0.075f, 0.88f));
        CreateLabel(pausePanel.transform, "ПАУЗА", 76, Color.white, TextAnchor.MiddleCenter,
            new Vector2(0.5f, 0.75f), Vector2.zero, new Vector2(700f, 115f), FontStyle.Bold);
        Button resumeButton = CreateButton(pausePanel.transform, "ПРОДОЛЖИТЬ",
            new Vector2(0.5f, 0.56f), new Vector2(420f, 90f));
        resumeButton.onClick.AddListener(ResumeGame);
        Button soundButton = CreateButton(pausePanel.transform, "ЗВУК",
            new Vector2(0.5f, 0.41f), new Vector2(420f, 82f));
        soundButtonText = soundButton.GetComponentInChildren<Text>();
        soundButton.onClick.AddListener(ToggleSound);
        Button graphicsButton = CreateButton(pausePanel.transform, "ГРАФИКА",
            new Vector2(0.5f, 0.27f), new Vector2(420f, 82f));
        qualityButtonText = graphicsButton.GetComponentInChildren<Text>();
        graphicsButton.onClick.AddListener(ToggleGraphics);

        hudPanel.SetActive(false);
        pausePanel.SetActive(false);
    }

    public void CollectCrystal(int crystalId)
    {
        if (!SnowfallProgress.MarkCrystalCollected(crystalId)) return;
        crystalsFound = SnowfallProgress.CountCollected(CrystalsRequired);
        if (audioManager != null)
        {
            if (crystalsFound >= CrystalsRequired) audioManager.PlayComplete();
            else audioManager.PlayCollect();
        }
        UpdateQuestLabel();
        ApplyQuestRewardIfComplete();
    }

    private void UpdateQuestLabel()
    {
        if (hintText == null) return;
        if (crystalCountText != null)
            crystalCountText.text = "КРИСТАЛЛЫ " + crystalsFound + "/" + CrystalsRequired;
        if (snowflakeCountText != null)
            snowflakeCountText.text = "СНЕЖИНКИ " + snowflakesFound + "/" + BonusSnowflakesRequired + " • БОНУС";

        if (crystalsFound < CrystalsRequired)
            hintText.text = crystalsFound == 0
                ? "Собери 5 ледяных кристаллов"
                : "Ледяные кристаллы: " + crystalsFound + "/" + CrystalsRequired;
        else if (snowflakesFound < BonusSnowflakesRequired)
            hintText.text = "Основная цель выполнена! Найди 3 бонусные снежинки";
        else
            hintText.text = "Все задания выполнены! Полярный маяк сияет у хижины";
    }

    private void ApplyQuestRewardIfComplete()
    {
        if (crystalsFound < CrystalsRequired || cabinLight == null) return;
        cabinLight.intensity = 5.5f;
        cabinLight.range = 17f;
        if (cabinInteraction != null)
            cabinInteraction.SetLanternBaseIntensity(cabinLight.intensity);
    }

    public void CollectBonusSnowflake(int snowflakeId)
    {
        if (!SnowfallProgress.MarkSnowflakeCollected(snowflakeId)) return;
        snowflakesFound = SnowfallProgress.CountSnowflakes(BonusSnowflakesRequired);
        if (audioManager != null)
        {
            if (snowflakesFound >= BonusSnowflakesRequired) audioManager.PlayComplete();
            else audioManager.PlayCollect();
        }
        UpdateQuestLabel();
        ApplyBonusRewardIfComplete();
    }

    private void ApplyBonusRewardIfComplete()
    {
        if (snowflakesFound < BonusSnowflakesRequired || bonusRewardCreated) return;
        bonusRewardCreated = true;
        GameObject beacon = new GameObject("Unlocked Aurora Beacon");
        beacon.transform.position = new Vector3(13f, 5.0f, 13f);

        Material auroraMaterial = MakeMaterial(new Color(0.36f, 0.88f, 1f), 0.92f);
        if (auroraMaterial.HasProperty("_EmissionColor"))
        {
            auroraMaterial.EnableKeyword("_EMISSION");
            auroraMaterial.SetColor("_EmissionColor", new Color(0.18f, 0.78f, 1f) * 3f);
        }
        GameObject core = GameObject.CreatePrimitive(PrimitiveType.Sphere);
        core.name = "Aurora Beacon Core";
        core.transform.SetParent(beacon.transform, false);
        core.transform.localScale = new Vector3(0.72f, 0.72f, 0.72f);
        core.GetComponent<Renderer>().sharedMaterial = auroraMaterial;
        Destroy(core.GetComponent<Collider>());

        Light beaconLight = beacon.AddComponent<Light>();
        beaconLight.type = LightType.Point;
        beaconLight.color = new Color(0.28f, 0.82f, 1f);
        beaconLight.intensity = 2.8f;
        beaconLight.range = 13f;

        GameObject glowObject = new GameObject("Aurora Beacon Particles");
        glowObject.transform.SetParent(beacon.transform, false);
        ParticleSystem particles = glowObject.AddComponent<ParticleSystem>();
        ParticleSystem.MainModule main = particles.main;
        main.loop = true;
        main.startLifetime = new ParticleSystem.MinMaxCurve(1.2f, 2.1f);
        main.startSpeed = new ParticleSystem.MinMaxCurve(0.12f, 0.42f);
        main.startSize = new ParticleSystem.MinMaxCurve(0.055f, 0.14f);
        main.startColor = new Color(0.35f, 0.9f, 1f, 0.78f);
        main.maxParticles = 80;
        ParticleSystem.EmissionModule emission = particles.emission;
        emission.rateOverTime = 18f;
        ParticleSystem.ShapeModule shape = particles.shape;
        shape.shapeType = ParticleSystemShapeType.Sphere;
        shape.radius = 0.62f;
        particles.Play();
    }

    private void ToggleSprint()
    {
        sprintEnabled = !sprintEnabled;
        if (player != null) player.SetSprinting(sprintEnabled);
        if (sprintButtonText != null) sprintButtonText.text = sprintEnabled ? "БЕГ: ВКЛ" : "БЕГ: ВЫКЛ";
    }

    private void UpdateStaminaHud()
    {
        if (staminaText == null || player == null) return;
        staminaHudTimer -= Time.deltaTime;
        if (staminaHudTimer > 0f) return;
        staminaHudTimer = 0.12f;
        int percent = Mathf.RoundToInt(player.StaminaNormalized * 100f);
        staminaText.text = "ВЫНОСЛИВОСТЬ " + percent + "%";
        staminaText.color = percent < 25
            ? new Color(1f, 0.58f, 0.48f)
            : new Color(0.72f, 0.92f, 1f);
        if (percent <= 1 && sprintEnabled)
        {
            sprintEnabled = false;
            if (sprintButtonText != null) sprintButtonText.text = "БЕГ: ВЫКЛ";
            player.SetSprinting(false);
        }
    }

    private void UpdateCompass()
    {
        if (compassText == null || player == null) return;
        bool bonusQuestActive = crystalsFound >= CrystalsRequired;
        Vector3[] targets = bonusQuestActive ? bonusSnowflakeLocations : crystalLocations;
        int nearestId = -1;
        float nearestDistance = float.MaxValue;

        for (int i = 0; i < targets.Length; i++)
        {
            bool alreadyCollected = bonusQuestActive
                ? SnowfallProgress.IsSnowflakeCollected(i)
                : SnowfallProgress.IsCrystalCollected(i);
            if (alreadyCollected) continue;
            float distance = Vector3.Distance(player.transform.position, targets[i]);
            if (distance < nearestDistance)
            {
                nearestDistance = distance;
                nearestId = i;
            }
        }

        if (nearestId < 0)
        {
            compassText.text = bonusQuestActive
                ? "✦ ВСЕ СНЕЖИНКИ НАЙДЕНЫ ✦"
                : "✦ ВСЕ КРИСТАЛЛЫ НАЙДЕНЫ ✦";
            return;
        }

        Vector3 direction = targets[nearestId] - player.transform.position;
        direction.y = 0f;
        float angle = Vector3.SignedAngle(player.transform.forward, direction.normalized, Vector3.up);
        string arrow = Mathf.Abs(angle) < 22f ? "↑" : (angle > 0f ? "↗" : "↖");
        if (angle > 55f) arrow = "→";
        if (angle < -55f) arrow = "←";
        if (angle > 135f || angle < -135f) arrow = "↓";
        string targetName = bonusQuestActive ? "СНЕЖИНКА" : "КРИСТАЛЛ";
        compassText.text = "БЛИЖАЙШИЙ " + targetName + "  " + arrow
            + "  " + Mathf.RoundToInt(nearestDistance) + " м";
    }

    private void PauseGame()
    {
        if (!gameStarted || isPaused) return;
        isPaused = true;
        Time.timeScale = 0f;
        UpdatePauseLabels();
        pausePanel.SetActive(true);
        if (weatherController != null) weatherController.SetRunning(false);
        if (cabinInteraction != null) cabinInteraction.SetGameplayActive(false);
    }

    private void ResumeGame()
    {
        isPaused = false;
        Time.timeScale = 1f;
        if (pausePanel != null) pausePanel.SetActive(false);
        if (weatherController != null) weatherController.SetRunning(true);
        if (cabinInteraction != null) cabinInteraction.SetGameplayActive(true);
    }

    private void ToggleSound()
    {
        if (audioManager != null) audioManager.SetMuted(!audioManager.IsMuted);
        UpdatePauseLabels();
    }

    private void ToggleGraphics()
    {
        int qualityCount = QualitySettings.names.Length;
        if (qualityCount == 0) return;
        int nextQuality = (QualitySettings.GetQualityLevel() + 1) % qualityCount;
        QualitySettings.SetQualityLevel(nextQuality, true);
        SnowfallProgress.SaveQuality(nextQuality);
        UpdatePauseLabels();
    }

    private void UpdatePauseLabels()
    {
        if (soundButtonText != null)
            soundButtonText.text = audioManager != null && audioManager.IsMuted ? "ЗВУК: ВЫКЛ" : "ЗВУК: ВКЛ";
        if (qualityButtonText != null)
        {
            string quality = QualitySettings.names.Length > 0
                ? QualitySettings.names[QualitySettings.GetQualityLevel()]
                : "СТАНДАРТ";
            qualityButtonText.text = "ГРАФИКА: " + quality;
        }
    }

    private void OnDestroy()
    {
        Time.timeScale = 1f;
        if (Instance == this) Instance = null;
    }

    private GameObject CreatePanel(string objectName, Transform parent, Color color)
    {
        GameObject panel = new GameObject(objectName, typeof(RectTransform), typeof(CanvasRenderer), typeof(Image));
        panel.transform.SetParent(parent, false);
        panel.GetComponent<Image>().color = color;
        RectTransform rect = panel.GetComponent<RectTransform>();
        rect.anchorMin = Vector2.zero; rect.anchorMax = Vector2.one;
        rect.offsetMin = Vector2.zero; rect.offsetMax = Vector2.zero;
        return panel;
    }

    private Text CreateLabel(Transform parent, string value, int fontSize, Color color,
        TextAnchor alignment, Vector2 anchor, Vector2 position, Vector2 size, FontStyle style)
    {
        GameObject labelObject = new GameObject("Text - " + value, typeof(RectTransform), typeof(CanvasRenderer), typeof(Text));
        labelObject.transform.SetParent(parent, false);
        Text label = labelObject.GetComponent<Text>();
        label.font = Resources.GetBuiltinResource<Font>("Arial.ttf");
        label.text = value; label.fontSize = fontSize; label.color = color;
        label.alignment = alignment; label.fontStyle = style;
        label.horizontalOverflow = HorizontalWrapMode.Wrap;
        label.verticalOverflow = VerticalWrapMode.Overflow;
        label.raycastTarget = false;
        SetRect(label.rectTransform, anchor, new Vector2(0.5f, 0.5f), position, size);
        return label;
    }

    private Button CreateButton(Transform parent, string caption, Vector2 anchor,
        Vector2 size, Vector2? position = null)
    {
        GameObject buttonObject = new GameObject("Button - " + caption,
            typeof(RectTransform), typeof(CanvasRenderer), typeof(Image), typeof(Button));
        buttonObject.transform.SetParent(parent, false);
        Image image = buttonObject.GetComponent<Image>();
        image.color = new Color(0.28f, 0.62f, 0.79f, 0.96f);
        Button button = buttonObject.GetComponent<Button>();
        button.targetGraphic = image;
        ColorBlock colors = button.colors;
        colors.normalColor = new Color(0.72f, 0.9f, 1f, 1f);
        colors.highlightedColor = Color.white;
        colors.pressedColor = new Color(0.48f, 0.72f, 0.85f, 1f);
        button.colors = colors;
        SetRect(buttonObject.GetComponent<RectTransform>(), anchor, new Vector2(0.5f, 0.5f),
            position ?? Vector2.zero, size);
        Text captionText = CreateLabel(buttonObject.transform, caption, 27, new Color(0.035f, 0.12f, 0.19f),
            TextAnchor.MiddleCenter, new Vector2(0.5f, 0.5f), Vector2.zero, size, FontStyle.Bold);
        captionText.rectTransform.anchorMin = Vector2.zero;
        captionText.rectTransform.anchorMax = Vector2.one;
        captionText.rectTransform.offsetMin = Vector2.zero;
        captionText.rectTransform.offsetMax = Vector2.zero;
        return button;
    }

    private void SetRect(RectTransform rect, Vector2 anchor, Vector2 pivot, Vector2 position, Vector2 size)
    {
        rect.anchorMin = anchor; rect.anchorMax = anchor; rect.pivot = pivot;
        rect.anchoredPosition = position; rect.sizeDelta = size;
    }

    private void StartGame()
    {
        gameStarted = true;
        menuPanel.SetActive(false);
        hudPanel.SetActive(true);
        player.SetCanMove(true);
        if (weatherController != null) weatherController.SetRunning(true);
        if (cabinInteraction != null) cabinInteraction.SetGameplayActive(true);
        UpdateQuestLabel();
    }
}