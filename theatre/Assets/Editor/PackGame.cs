using System.IO;
using UnityEditor;
using UnityEditor.Build;
using UnityEditor.Build.Reporting;
using UnityEditor.SceneManagement;
using UnityEngine;
using UnityEngine.Rendering;

namespace Firefly.EditorTools
{
    public static class PackGame
    {
        const string MainPath="Assets/Garden.unity";

        // 图标、横屏范围和包名都由这个入口设置。发布签名由构建者在本机单独保管。
        [MenuItem("萤火剧场/准备独立工程")]
        public static void Prepare()
        {
            if(!File.Exists(MainPath))
            {
                var scene=EditorSceneManager.NewScene(NewSceneSetup.EmptyScene,NewSceneMode.Single);
                new GameObject("萤火剧场").AddComponent<FireflyTheatre>();
                if(!EditorSceneManager.SaveScene(scene, MainPath))throw new BuildFailedException("场景保存失败");
            }
            EditorBuildSettings.scenes=new[]{new EditorBuildSettingsScene(MainPath,true)};
            PlayerSettings.companyName="Little Learning Lab";
            PlayerSettings.productName="萤火剧场";
            PlayerSettings.bundleVersion="1.0.0";
            var target=NamedBuildTarget.Android;
            PlayerSettings.SetApplicationIdentifier(target,"org.littlelearninglab.theatre");
            PlayerSettings.Android.bundleVersionCode=1;
            PlayerSettings.Android.minSdkVersion=(AndroidSdkVersions)26;
            PlayerSettings.Android.targetSdkVersion=(AndroidSdkVersions)36;
            PlayerSettings.SetScriptingBackend(target,ScriptingImplementation.IL2CPP);
            PlayerSettings.Android.targetArchitectures=AndroidArchitecture.ARM64;
            PlayerSettings.SetManagedStrippingLevel(target,ManagedStrippingLevel.Low);
            PlayerSettings.Android.forceInternetPermission=false;
            PlayerSettings.Android.forceSDCardPermission=false;
            PlayerSettings.Android.renderOutsideSafeArea=true;
            PlayerSettings.defaultInterfaceOrientation=UIOrientation.AutoRotation;
            PlayerSettings.allowedAutorotateToPortrait=false;
            PlayerSettings.allowedAutorotateToPortraitUpsideDown=false;
            PlayerSettings.allowedAutorotateToLandscapeLeft=true;
            PlayerSettings.allowedAutorotateToLandscapeRight=true;
            PlayerSettings.SetUseDefaultGraphicsAPIs(BuildTarget.Android,false);
            PlayerSettings.SetGraphicsAPIs(BuildTarget.Android,new[]{GraphicsDeviceType.OpenGLES3});
            var icon=AssetDatabase.LoadAssetAtPath<Texture2D>("Assets/FireflyIcon.png");
            if(icon==null)throw new BuildFailedException("未能载入桌面图标");
            PlayerSettings.SetIcons(NamedBuildTarget.Unknown,new[]{icon},IconKind.Any);
            AssetDatabase.SaveAssets();
            RulesCheck.Run();
            Debug.Log("FIREFLY_PROJECT_OK");
        }

        [MenuItem("萤火剧场/构建安卓体验包")]
        public static void Android()
        {
            Prepare();
            RulesCheck.Audio();
            Directory.CreateDirectory("build");
            EditorUserBuildSettings.buildAppBundle=false;
            var options=new BuildPlayerOptions
            {
                target=BuildTarget.Android, scenes=new[]{MainPath},
                locationPathName="build/theatre.apk",options=BuildOptions.None
            };
            // IL2CPP 的少数原生诊断会展开编译时文件名。只在本次安卓编译中替换用户目录。
            var home=System.Environment.GetFolderPath(System.Environment.SpecialFolder.UserProfile);
            var previous=PlayerSettings.GetAdditionalIl2CppArgs();
            BuildReport report;
            try
            {
                if(!string.IsNullOrEmpty(home) && home.IndexOfAny(new[]{' ', '"', '\n', '\r', '\t'})<0)
                {
                    string flags="--compiler-flags=\"-ffile-prefix-map="+home+"=/build-home\"";
                    PlayerSettings.SetAdditionalIl2CppArgs((previous+" "+flags).Trim());
                }
                report=BuildPipeline.BuildPlayer(options);
            }
            finally
            {
                PlayerSettings.SetAdditionalIl2CppArgs(previous);
            }
            if(report.summary.result!=BuildResult.Succeeded)
                throw new BuildFailedException("安卓构建失败 "+report.summary.result);
            Debug.Log("FIREFLY_ANDROID_OK "+report.summary.totalSize);
        }
    }
}
