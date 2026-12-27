using System;
using System.Collections.Generic;
using UnityEngine;
using UnityEngine.Rendering;

namespace Firefly
{
    // 将同一道具的糖霜、描金和珠饰写入一个顶点色网格，只在首次上场时生成。
    sealed partial class SugarMesh
    {
        readonly List<Vector3> v = new List<Vector3>(2048);
        readonly List<Vector3> n = new List<Vector3>(2048);
        readonly List<Color32> colors = new List<Color32>(2048);
        readonly List<int> t = new List<int>(4096);
        const float Tau = Mathf.PI * 2;
        public static readonly Color Cream = Hex("fff3d5"), Gold = Hex("ffbf49"), Rose = Hex("ff558f"),
            Mint = Hex("48daca"), Indigo = Hex("6256aa"), Wood = Hex("d27a43"), Lilac = Hex("c08efa");
        public static readonly Color[] Tones = {Rose, Hex("54d8eb"), Lilac};
        public static Color Hex(string code)
        {
            ColorUtility.TryParseHtmlString("#" + code, out var c);
            return c;
        }
        public Mesh Make(string key)
        {
            var mesh = new Mesh {name = key};
            if (v.Count > 65534) mesh.indexFormat = IndexFormat.UInt32;
            mesh.SetVertices(v);
            mesh.SetNormals(n);
            mesh.SetColors(colors);
            mesh.SetTriangles(t, 0);
            mesh.RecalculateBounds();
            mesh.UploadMeshData(true);
            return mesh;
        }

        void Vertex(Vector3 p, Vector3 normal, Color color)
        {
            v.Add(p);
            n.Add(normal.normalized);
            colors.Add(color);
        }

        void Face(int a, int b, int c)
        {
            // 截面端盖和带曲率的外壁方向不同，按外法线统一绕序。
            bool flip = Vector3.Dot(Vector3.Cross(v[b]-v[a], v[c]-v[a]),n[a]+n[b]+n[c]) < 0;
            t.Add(a); t.Add(flip ? c : b); t.Add(flip ? b : c);
        }

        void Rows(int first, int steps, int rings)
        {
            for (int j=0; j<rings; j++)
            for (int i=0; i<steps; i++)
            {
                int a = first + j*steps+i, b = first+j*steps+(i+1)%steps;
                Face(a,b,b+steps); Face(b+steps,a+steps,a);
            }
        }

        public void Orb(Vector3 center, Vector3 size, Color tone, float angle=0, int steps=16, int rings=10)
        {
            var rotation = Quaternion.Euler(0,0,angle);
            int first = v.Count;
            for (int j=0; j<=rings; j++)
            {
                float phi = Mathf.PI * j/rings;
                for (int i=0; i<steps; i++)
                {
                    float theta = Tau*i/steps;
                    var d = new Vector3(Mathf.Cos(theta)*Mathf.Sin(phi), Mathf.Cos(phi), Mathf.Sin(theta)*Mathf.Sin(phi));
                    var norm = new Vector3(d.x/size.x,d.y/size.y,d.z/size.z);
                    Vertex(center+rotation*Vector3.Scale(d,size)*0.5f, rotation*norm, tone);
                }
            }
            Rows(first,steps,rings);
        }
        public void Pearl(Vector3 at, float size, Color tone) => Orb(at,Vector3.one*size,tone,0,9,6);

        // 通过一组半径和高度的旋转截面做连续倒角。
        public void Lathe(Vector3 at, Color tone, params Vector2[] profile)
        {
            const int steps=48;
            int first = v.Count;
            for (int j=0;j<profile.Length;j++)
            {
                Vector2 tangent = (profile[Math.Min(j+1,profile.Length-1)]-profile[Math.Max(j-1,0)]).normalized;
                for (int i=0;i<steps;i++)
                {
                    float theta=Tau*i/steps;
                    Vector3 radial=new Vector3(Mathf.Cos(theta),0,Mathf.Sin(theta));
                    Vertex(at+radial*profile[j].x+Vector3.up*profile[j].y,radial*tangent.y-Vector3.up*tangent.x,tone);
                }
            }
            Rows(first,steps,profile.Length-1);
        }

        public void Drum(Vector3 at,float r,float h,Color tone, float taper=1)
        {
            float b=Mathf.Min(0.14f*r,0.19f*h), high=taper*r;
            Lathe(at,tone,new Vector2(0,-h/2),new Vector2(r-b,-h/2),new Vector2(r,-h/2+b),
                new Vector2(high,h/2-b),new Vector2(high-b,h/2),new Vector2(0,h/2));
        }

        public void Ring(Vector3 at,float radius,float width,Color tone,Vector3 angle=default,float oval=1)
        {
            int first=v.Count;
            var rotation=Quaternion.Euler(angle);
            for (int j=0; j<=8; j++)
            for (int i=0; i<44; i++)
            {
                float a=Tau*i/44, b=Tau*j/8;
                var center=new Vector3(Mathf.Cos(a),0,Mathf.Sin(a)*oval);
                var normal=new Vector3(Mathf.Cos(a),0,Mathf.Sin(a)/oval).normalized*Mathf.Cos(b)+Vector3.up*Mathf.Sin(b);
                Vertex(at+rotation*(center*radius+normal*width),rotation*normal,tone);
            }
            Rows(first,44,8);
        }

        // 面向镜头的圆角爱心或五角星。用三层截面做糖果高光边。
        public void Jewel(Vector3 at, float width, Color tone, bool heart = false, float turn=0)
        {
            const int count=80;
            var rotation=Quaternion.Euler(0,0,turn);
            Vector2[] points=new Vector2[count];
            for (int i=0;i<count;i++)
            {
                float a=Tau*i/count;
                float s=Mathf.Sin(a), c=Mathf.Cos(a);
                if (heart) points[i]=new Vector2(16*s*s*s,13*c-5*Mathf.Cos(2*a)-2*Mathf.Cos(3*a)-Mathf.Cos(4*a)+2)/32;
                else
                {
                    int index=i/8;
                    float k=i%8/8f, a0=Tau*index/10f,a1=a0+Tau/10f;
                    float r0=index%2==0?0.5f:0.265f, r1=0.765f-r0;
                    points[i]=Vector2.Lerp(new Vector2(Mathf.Sin(a0),Mathf.Cos(a0))*r0,new Vector2(Mathf.Sin(a1),Mathf.Cos(a1))*r1,k);
                }
            }
            int first=v.Count;
            float[] scales={0,0.85f,1f,1f,0.87f,0};
            float[] depths={0.11f,0.098f,0.05f,-0.05f,-0.10f,-0.138f};
            for(int j=0;j<scales.Length;j++)
            for(int i=0;i<count;i++)
            {
                var p=points[i];
                var tan=points[(i+1)%count]-points[(i+count-1)%count];
                var normal = new Vector3(-tan.y,tan.x,0).normalized;
                normal = j==0?Vector3.forward:j==5?Vector3.back:normal+(j<3?1:-1)*Vector3.forward*(j==1||j==4?1.8f:0.25f);
                Vertex(at+rotation*new Vector3(p.x*scales[j],p.y*scales[j],depths[j])*width,rotation*normal,tone);
            }
            Rows(first,count,scales.Length-1);
        }

        public void Flower(Vector3 at,float size,Color tone)
        {
            for(int i=0;i<5;i++)
            {
                float a=i*Tau/5;
                Orb(at+new Vector3(Mathf.Sin(a),Mathf.Cos(a),0)*size*0.30f,
                    new Vector3(0.39f,0.54f,0.22f)*size,tone,-72*i,10,6);
            }
            Pearl(at+Vector3.back*size*0.12f,size*0.37f,Gold);
        }
    }
}
