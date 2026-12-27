using System;
using System.Collections.Generic;
using UnityEngine;
using Object = UnityEngine.Object;
using static Firefly.SugarMesh;

namespace Firefly
{
    // 相机、触控和界面共用同一个安全区。采用左上角为原点的剧场坐标。
    public readonly struct Frame
    {
        public readonly float Scale;
        public readonly Vector2 Center;
        public Frame(Rect safe)
        {
            if (safe.width <= 0 || safe.height <= 0) safe = new Rect(0, 0, Screen.width, Screen.height);
            Scale = Mathf.Max(.01f, Mathf.Min(safe.width / 1600f, safe.height / 900f));
            Center = safe.center;
        }
        public Vector2 ScreenPoint(Vector2 p) => Center + new Vector2(p.x - 800, 450 - p.y) * Scale;
        public Vector2 DesignPoint(Vector2 p) => new Vector2(800, 450) + Vector2.Scale((p-Center)/Scale, new Vector2(1,-1));
    }

    public sealed class Meadow : IDisposable
    {
        public enum Move { None, Float, Hint, Wings, Sway, Nod, Bounce, Flutter, Mouth }

        sealed class Puppet
        {
            public Transform node;
            public MeshFilter mesh;
            public Vector3 start;
            public float size, angle, speed, offset;
            public Move motion;
        }

        readonly Transform host;
        readonly Camera lens;
        readonly Material clay;
        readonly Dictionary<string, Mesh> shapes = new Dictionary<string, Mesh>();
        readonly List<Puppet> pool = new List<Puppet>();
        int count;

        public Meadow(Transform parent)
        {
            host = parent;
            lens = new GameObject("四季镜头").AddComponent<Camera>();
            lens.transform.SetParent(parent,false);
            lens.orthographic = true;
            lens.nearClipPlane = .1f;
            lens.farClipPlane = 4500;
            lens.clearFlags = CameraClearFlags.SolidColor;
            lens.allowHDR = false;
            lens.allowMSAA = true;
            lens.gameObject.AddComponent<AudioListener>();
            clay = new Material(Resources.Load<Shader>("Glaze"));
        }

        public void Fit(Frame f)
        {
            lens.orthographicSize = Screen.height * .5f / f.Scale;
            Vector2 d = (new Vector2(Screen.width, Screen.height) * .5f - f.Center) / f.Scale;
            lens.transform.position = new Vector3(d.x, d.y, -1800);
        }

        public static Mesh Shape(string key)
        {
            var m = new SugarMesh();
            var p = Vector3.zero;
            var v = Vector3.back;
            if (key.StartsWith("land/")) Landscape(m, int.Parse(key.Substring(5)));
            else if (key.StartsWith("bug/")) Firefly(m, key.Substring(4));
            else if (key.StartsWith("base/")) StoryToys.Build(m, "setting", int.Parse(key.Substring(5)));
            else if (key == "shine") m.Jewel(p, 1, Gold);
            else if (key == "mouth") m.Orb(p,new Vector3(1,.85f,.2f),Hex("732c3c"));
            else if (key == "halo")
            {
                m.Ring(p, .47f, .026f, Gold, new Vector3(90,0,0));
                m.Pearl(new Vector3(-.3f,.36f,-.05f), .084f, Cream);
                m.Pearl(new Vector3(.365f,-.29f,-.05f), .061f, Cream);
            }
            else if (key == "wing")
            {
                m.Orb(p, new Vector3(.46f,.9f,.15f), Hex("8ddfdf"), -33);
                m.Orb(v*.052f, new Vector3(.32f,.77f,.105f), Hex("c5f8e2"), -33);
                m.Pearl(new Vector3(.14f,.26f,-.083f),.11f,Cream);
            }
            else StoryToys.Build(m, "toy", StoryToys.Id(key));
            return m.Make(key);
        }

        public void Clear(int season)
        {
            for (int i=0; i<count; ++i) pool[i].node.gameObject.SetActive(false);
            count = 0;
            lens.backgroundColor = Hex(new[]{"bfeae5","afe7fb","ffe4bf","a7c9eb"}[season]);
            Add("land/"+season, 800, 450, 1, 680);
        }

        public void Add(string key, float x, float y, float size, float depth = 0,
                        Move motion = Move.None, float turn = 0, float offset = 0, float rate = 1)
        {
            if (!shapes.TryGetValue(key, out var mesh)) shapes.Add(key, mesh = Shape(key));
            if (count == pool.Count)
            {
                var go = new GameObject("糖瓷");
                go.transform.SetParent(host,false);
                var filter = go.AddComponent<MeshFilter>();
                go.AddComponent<MeshRenderer>().sharedMaterial = clay;
                pool.Add(new Puppet {node=go.transform,mesh=filter});
            }
            Puppet a = pool[count++];
            a.node.gameObject.SetActive(true);
            a.mesh.sharedMesh = mesh;
            a.start = new Vector3(x-800,450-y,depth);
            a.node.localPosition = a.start;
            a.node.localScale = Vector3.one*size;
            a.node.localRotation = Quaternion.Euler(0,0,turn);
            a.size=size; a.motion=motion; a.angle=turn; a.offset=offset; a.speed=rate;
        }

        public void Host(float x, float y, float size, Outfit outfit, bool talking)
        {
            // 头、口型和前后翅分开动作。翅膀在后，避免振翅时挡住眼睛。
            for (int side=-1; side<=1; side+=2)
            {
                Add("wing",x+side*size*.37f,y+size*.07f,size*.62f,136,Move.Wings,side*28-33,side);
                Add("wing",x+side*size*.32f,y+size*.25f,size*.44f,134,Move.Wings,side*72-33,side);
            }
            Add("bug/"+outfit.Code,x,y,size,-5,Move.Nod);
            Add("mouth",x,y+size*.019f,size*.083f,-5-size*.367f,talking?Move.Mouth:Move.Nod);
        }

        public void Tick(float clock, bool calm, bool speaking)
        {
            for(int i=0;i<count;i++)
            {
                Puppet a=pool[i];
                if(a.motion==Move.None)continue;
                float t=clock*a.speed;
                float wave=calm?0:Mathf.Sin(2.3f*t+a.offset);
                float sway=calm?0:Mathf.Sin(t*3.4f);
                float x=1,y=1,dy=0,angle=a.angle,turn=0;
                switch(a.motion)
                {
                    case Move.Float: dy=wave*7;turn=wave*7;break;
                    case Move.Hint: x=y=1.04f+wave*.047f;break;
                    case Move.Wings: angle+=a.offset*12*sway;dy=sway*6;turn=wave*13;break;
                    case Move.Nod: dy=sway*6;break;
                    case Move.Mouth:
                        dy=sway*6;
                        y=speaking&&!calm ? .84f+.44f*Mathf.Sin(clock*23):.47f;
                        break;
                    case Move.Sway: angle+=wave*11;break;
                    case Move.Bounce: dy=calm?0:Mathf.Abs(Mathf.Sin(t*4))*19;break;
                    case Move.Flutter: dy=wave*9;angle+=wave*4;break;
                }
                a.node.localPosition=a.start+Vector3.up*dy;
                a.node.localScale=new Vector3(x,y,1)*a.size;
                a.node.localRotation=Quaternion.Euler(0,turn,angle);
            }
        }

        static void Firefly(SugarMesh m,string outfit)
        {
            var coat = new[]{Hex("258e82"),Hex("ef7951"),Hex("7d72c2")}[outfit[1]-'0'];
            var cap = new[]{Hex("62b85c"),Hex("ffb347"),Hex("e05a72")}[outfit[0]-'0'];
            var ink=Hex("442741");
            void Oval(float x,float y,float z,float w,float h,float depth,Color c,float r=0)
                =>m.Orb(new Vector3(x,y,z),new Vector3(w,h,depth),c,r,22,12);
            Oval(0,-.26f,0,.49f,.48f,.44f,coat);
            Oval(0,-.36f,-.08f,.365f,.31f,.356f,Gold);
            Oval(0,-.36f,-.12f,.302f,.23f,.320f,Hex("ffef96"));
            Oval(0,.058f,0,.807f,.678f,.642f,coat);
            Oval(0,.065f,-.116f,.716f,.583f,.501f,Hex("ffe3af"));
            for(int s=-1;s<=1;s+=2)
            {
                Oval(.146f*s,.089f,-.346f,.105f,.14f,.054f,ink);
                m.Pearl(new Vector3(.146f*s-.014f,.114f,-.372f),.037f,Color.white);
                Oval(.236f*s,-.013f,-.302f,.105f,.049f,.035f,Hex("fa9275"));
                Oval(.125f*s,.384f,.008f,.043f,.308f,.044f,ink,-s*24);
                m.Pearl(new Vector3(.184f*s,.519f,.006f),.106f,Gold);
                Oval(.244f*s,-.232f,-.111f,.127f,.19f,.122f,Cream,s*34);
            }
            Oval(0,.313f,0,.777f,.206f,.66f,cap);
            Oval(-.084f,.398f,.026f,.497f,.24f,.492f,cap,16);
            m.Flower(new Vector3(.171f,.309f,-.279f),.181f,Tones[outfit[2]-'0']);
        }

        static void Landscape(SugarMesh m,int season)
        {
            var ground = new[]{"87d381","69cbcf","edb263","a1cde5"};
            var foliage = new[]{"65b976","38b3b6","ed9850","76a9c9"};
            var grass=Hex(ground[season]);
            var leaf=Hex(foliage[season]);
            void Oval(float x,float y,float z,float w,float h,float d,Color c,float r=0)
                =>m.Orb(new Vector3(x,y,z),new Vector3(w,h,d),c,r,28,12);
            // 画面两侧延伸到超宽手机的边缘，中间留给孩子操作。
            Oval(529,325,366,182,182,121,Hex(season==3?"fff5dc":"ffeaa1"));
            for(int side=-1;side<=1;side+=2)
            {
                for(int i=-1;i<=1;i++)Oval(side*(331+i*87),303-i*i*33,240,195,112,80,Cream);
                Oval(676*side,-182,217,1300,667,275,leaf);
                Oval(939*side,-171,172,636,698,235,grass);
            }
            Oval(0,-468,47,4600,690,323,grass);
            Oval(0,-543,-44,2160,592,172,Hex(season==3?"f2faf7":"ffe1a3"));
            for(int side=-1; side<=1; side+=2)
            {
                for(int j=0;j<4;j++)
                {
                    float px=side*(791+j*146);
                    Oval(px,-43,0,51,630,58,Wood);
                    for(int i=0;i<4;i++)Oval(px+65*Mathf.Cos(i*1.8f),140+72*Mathf.Sin(i*1.8f),-100-i*3,224,260,165,leaf);
                    Oval(px,235,-110,207,118,174,season==3?Cream:grass);
                }
                for(int i=0;i<8;i++)
                {
                    float x=side*(563+83*i),y=-333+43*Mathf.Sin(i*2);
                    Oval(x,y,-207,97,167,78,leaf,side*32);
                    m.Flower(new Vector3(x,y+30,-264),67,i%2==0?Cream:Rose);
                }
            }
        }

        public void Dispose()
        {
            foreach(var item in shapes.Values)Object.Destroy(item);
            Object.Destroy(clay);
        }
    }
}
