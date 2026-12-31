#if UNITY_EDITOR
using System.IO;
using UnityEditor;
using UnityEditor.SceneManagement;
using UnityEngine;
using UnityEngine.SceneManagement;

[InitializeOnLoad]
public static class SnowfallProjectSetup
{
    private const string ScenePath = "Assets/Scenes/Main.unity";

    static SnowfallProjectSetup()
    {
        EditorApplication.delayCall += EnsureProjectSetup;
    }

    [MenuItem("Snowfall 3D/Generate Main Scene and Android Settings")]
    public static void EnsureProjectSetup()
    {
        if (EditorApplication.isCompiling || EditorApplication.isUpdating) return;
        Directory.CreateDirectory("Assets/Scenes");
        Directory.CreateDirectory("Assets/Scripts");

        if (!File.Exists(ScenePath))
        {
            Scene scene = EditorSceneManager.NewScene(NewSceneSetup.EmptyScene, NewSceneMode.Single);
            GameObject bootstrap = new GameObject("Snowfall Game");
            bootstrap.AddComponent<SnowfallBootstrap>();
            EditorSceneManager.SaveScene(scene, ScenePath);
            Debug.Log("Snowfall 3D: Main scene generated.");
        }

        EditorBuildSettings.scenes = new[]
        {
            new EditorBuildSettingsScene(ScenePath, true)
        };

        PlayerSettings.productName = "Snowfall 3D";
        PlayerSettings.companyName = "Snowfall Studio";
        PlayerSettings.defaultInterfaceOrientation = UIOrientation.LandscapeLeft;
        PlayerSettings.allowedAutorotateToPortrait = false;
        PlayerSettings.allowedAutorotateToPortraitUpsideDown = false;
        PlayerSettings.allowedAutorotateToLandscapeLeft = true;
        PlayerSettings.allowedAutorotateToLandscapeRight = true;
        PlayerSettings.SetApplicationIdentifier(BuildTargetGroup.Android, "com.snowfall3d.game");
        PlayerSettings.Android.minSdkVersion = AndroidSdkVersions.AndroidApiLevel26;
        AssetDatabase.SaveAssets();
    }
}
#endif