#if UNITY_EDITOR
using System.IO;
using UnityEditor;
using UnityEditor.Build;
using UnityEditor.Build.Reporting;
using UnityEngine;

public static class SnowfallBuild
{
    public static void BuildAndroid()
    {
        Debug.Log("Snowfall 3D: preparing Android build...");
        SnowfallProjectSetup.EnsureProjectSetup();

        string[] scenes = new string[EditorBuildSettings.scenes.Length];
        int enabledCount = 0;
        foreach (EditorBuildSettingsScene scene in EditorBuildSettings.scenes)
        {
            if (scene.enabled && File.Exists(scene.path))
                scenes[enabledCount++] = scene.path;
        }

        if (enabledCount == 0)
            throw new System.Exception("No enabled Unity scenes found. Run Snowfall 3D > Generate Main Scene and Android Settings.");

        string[] enabledScenes = new string[enabledCount];
        System.Array.Copy(scenes, enabledScenes, enabledCount);

        Directory.CreateDirectory("build/Android");
        PlayerSettings.productName = "Snowfall 3D";
        PlayerSettings.companyName = "Snowfall Studio";
        PlayerSettings.SetApplicationIdentifier(BuildTargetGroup.Android, "com.snowfall3d.game");
        PlayerSettings.defaultInterfaceOrientation = UIOrientation.LandscapeLeft;
        PlayerSettings.Android.minSdkVersion = AndroidSdkVersions.AndroidApiLevel26;
        PlayerSettings.Android.targetSdkVersion = AndroidSdkVersions.AndroidApiLevelAuto;
        PlayerSettings.Android.targetArchitectures = AndroidArchitecture.ARM64;
        PlayerSettings.SetScriptingBackend(BuildTargetGroup.Android, ScriptingImplementation.IL2CPP);

        BuildPlayerOptions options = new BuildPlayerOptions
        {
            scenes = enabledScenes,
            locationPathName = "build/Android/Snowfall3D.apk",
            target = BuildTarget.Android,
            targetGroup = BuildTargetGroup.Android,
            options = BuildOptions.None
        };

        BuildReport report = BuildPipeline.BuildPlayer(options);
        if (report.summary.result != BuildResult.Succeeded)
        {
            Debug.LogError("Snowfall 3D Android build failed: " + report.summary.result +
                           ". Errors: " + report.summary.totalErrors);
            EditorApplication.Exit(1);
            return;
        }

        Debug.Log("Snowfall 3D APK created: " + options.locationPathName +
                  " (" + report.summary.totalSize + " bytes)");
    }
}
#endif