#if UNITY_ANDROID
using System.IO;
using System.Xml;
using UnityEditor.Android;

namespace Firefly.EditorTools
{
    // 运行时只使用随包文件。合并安卓清单前关闭联网和自动备份，保留本机进度。
    public sealed class OfflineAndroid : IPostGenerateGradleAndroidProject
    {
        public int callbackOrder => 1000;
        public void OnPostGenerateGradleAndroidProject(string path)
        {
            string manifest=Path.Combine(path,"src","main","AndroidManifest.xml");
            var doc=new XmlDocument {PreserveWhitespace=true};
            doc.Load(manifest);
            const string android="http://schemas.android.com/apk/res/android";
            var application=(XmlElement)doc.SelectSingleNode("/manifest/application");
            if(application==null)throw new UnityEditor.Build.BuildFailedException("安卓清单没有应用节点");
            application.SetAttribute("allowBackup",android,"false");
            application.SetAttribute("fullBackupContent",android,"false");
            foreach(XmlElement permission in doc.SelectNodes("/manifest/uses-permission"))
            {
                if(permission.GetAttribute("name",android)=="android.permission.INTERNET")
                    permission.ParentNode.RemoveChild(permission);
            }
            doc.Save(manifest);
            UnityEngine.Debug.Log("FIREFLY_LOCAL_SAVE_OK manifest");
        }
    }
}
#endif
