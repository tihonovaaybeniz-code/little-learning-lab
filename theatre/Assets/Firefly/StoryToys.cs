using System;
using UnityEngine;
using static Firefly.SugarMesh;

namespace Firefly
{
    // 桌上的糖瓷小物和带回小屋的铃共用形状。只按名字引用，网格编号不写入存档。
    static class StoryToys
    {
        static readonly string[] names={
            "clock","bread","vault","flask","pie","clover","candy","cake","note","shoe","mirror","berry",
            "camera","paw","candle","stamp","letter","bubble","case","flower","gem","broccoli","cup",
            "heart","star","ball","book","moon","drop","sun","leaf","key","ribbon","cloud","bell","pencil","ear","flag","butterfly",
            "satchel","badge","paper","floss","tray","pot","handle","wing","carpet","calendar","robot","ice"
        };
        public static bool IsGiftToken(string name) => Exists(name);
        public static bool Exists(string name)=>Array.IndexOf(names,name)>=0;
        public static int Id(string name)
        {
            int i=Array.IndexOf(names,name);
            if(i<0)throw new ArgumentException("缺少故事物件 "+name);
            return i;
        }
        static Vector3 V(float x,float y,float z=0)=>new Vector3(x,y,z);
        static readonly Color Blue=Hex("2684cb"),Teal=Hex("0d9b89"),Green=Hex("60bc41"),Red=Hex("ee415d"),
            Peach=Hex("ffa545"),Cocoa=Hex("783f49"),Plum=Hex("623693"),Sky=Hex("73e9fc");
        static readonly Vector3 FrontRing=V(90,0);

        public static void Build(SugarMesh m,string kind,int id)
        {
            var o=Vector3.zero;
            var tone=Tones[id%3];
            if(kind=="setting")
            {
                // 实心圆托、凹槽、翻牌背面和完成后的薄荷色圈。圆托外接直径为 1。
                var rim=id==0?Gold:id==1?Indigo:id==2?Mint:Rose;
                m.Orb(o,V(1,1,.17f),rim,0,32,10);
                m.Orb(V(0,0,-.048f),V(.927f,.927f,.12f),id==1?Lilac:id==2?Hex("c5fff1"):Cream,0,32,10);
                m.Ring(V(0,0,-.073f),.445f,.018f,id==1?Plum:Color.white,FrontRing);
                if(id==1)m.Jewel(V(0,0,-.111f),.49f,Cream);
                return;
            }
            if(kind=="chime")
            {
                // 玻璃风铃外壳、金边、挂环和可辨识的垂饰。正面留给本章标志。
                m.Ring(V(0,.447f,0),.085f,.024f,Gold,FrontRing);
                m.Pearl(V(0,.378f,0),.142f,tone);
                m.Lathe(o,tone,new Vector2(0,.371f),new Vector2(.18f,.34f),new Vector2(.319f,.221f),
                    new Vector2(.347f,.07f),new Vector2(.37f,-.138f),new Vector2(.428f,-.239f),
                    new Vector2(.46f,-.275f),new Vector2(.447f,-.31f),new Vector2(0,-.31f));
                m.Ring(V(0,-.27f),.447f,.026f,Gold);
                m.Ring(V(0,-.221f),.419f,.013f,Cream);
                m.Orb(V(0,.045f,-.316f),V(.60f,.574f,.12f),Cream,0,24,12);
                m.Ring(V(0,.045f,-.333f),.291f,.016f,Gold,FrontRing,.946f);
                m.Drum(V(0,-.39f),.017f,.21f,Gold);
                if(id%3==0)m.Jewel(V(0,-.477f),.227f,Gold,true);
                else if(id%3==1)m.Jewel(V(0,-.477f),.229f,Gold);
                else m.Flower(V(0,-.47f),.196f,Cream);
                return;
            }

            // 小物都以图案中心为原点、正面朝负 Z。轮廓不同，不必靠文字或颜色做题。
            void Oval(float x,float y,float w,float h,Color c,float z=0,float tilt=0,float depth=.14f)
                =>m.Orb(V(x,y,z),V(w,h,depth),c,tilt);
            void Dot(float x,float y,float size,Color c,float z=-.12f)=>m.Pearl(V(x,y,z),size,c);
            void Edge(float x,float y,float r,float width,Color c,float z=-.07f,float stretch=1)
                =>m.Ring(V(x,y,z),r,width,c,FrontRing,stretch);
            void Stroke(float x,float y,float u,float v,float width,Color c,float z=-.1f)
                =>Oval((x+u)/2,(y+v)/2,Mathf.Sqrt((u-x)*(u-x)+(v-y)*(v-y))+width*.56f,width,c,z,
                    Mathf.Atan2(v-y,u-x)*Mathf.Rad2Deg,width);
            void Gleam(float x,float y)=>Oval(x,y,.15f,.067f,Color.white,-.185f,42,.026f);
            switch(names[id])
            {
                case "floss":
                    Stroke(0,-.47f,0,.04f,.08f,Wood);
                    Oval(0,.055f,.63f,.68f,Rose);
                    for(int i=-1;i<=1;i++)Dot(i*.21f,.17f-.1f*i*i,.41f,Hex("ffaccb"),-.08f);
                    Gleam(-.16f,.19f);break;
                case "tray":
                    Oval(0,0,.99f,.45f,Gold);Oval(0,.035f,.86f,.32f,Cream,-.073f);
                    Oval(0,.04f,.67f,.22f,Peach,-.115f);break;
                case "pot":
                    for(int i=0;i<5;i++)Stroke(-.18f-.025f*i,-.31f+.115f*i,.18f+.025f*i,-.31f+.115f*i,.17f,Peach,0);
                    Stroke(-.375f,.206f,.375f,.206f,.147f,Cocoa);
                    m.Jewel(V(0,-.076f,-.129f),.21f,Cream,true);break;
                case "handle":
                    Edge(0,0,.28f,.085f,Blue,0,1.28f);Gleam(.05f,.35f);break;
                case "wing":
                    Oval(-.092f,.08f,.443f,.873f,Plum,0,36);
                    Oval(.158f,-.159f,.56f,.46f,Rose,-.03f,25);
                    Oval(-.109f,.113f,.3f,.662f,Lilac,-.088f,36);
                    Dot(-.161f,.22f,.154f,Cream,-.16f);break;
                case "carpet":
                    for(int i=-3;i<=3;i++)Stroke(-.38f,i*.092f,.38f,i*.092f,.142f,Mathf.Abs(i)==3?Gold:Plum,0);
                    for(int i=-1;i<=1;i++)m.Jewel(V(i*.247f,0,-.14f),.237f,Gold);break;
                case "calendar":
                    for(int i=-3;i<=3;i++)Stroke(-.31f,i*.094f,.31f,i*.094f,.17f,i>=2?Red:Cream,0);
                    for(int i=-1;i<=1;i+=2)Stroke(.19f*i,.236f,.19f*i,.428f,.073f,Blue);
                    m.Jewel(V(0,-.078f,-.13f),.344f,Rose,true);break;
                case "robot":
                    Stroke(0,.13f,0,.4f,.072f,Blue);Dot(0,.41f,.137f,Gold);
                    Oval(0,-.064f,.942f,.718f,Blue);Oval(0,-.016f,.749f,.419f,Indigo,-.082f);
                    for(int i=-1;i<=1;i+=2)Dot(i*.178f,0,.144f,Sky,-.173f);
                    Stroke(-.1f,-.289f,.1f,-.289f,.04f,Cream);break;
                case "ice":
                    for(int i=-3;i<=3;i++)Stroke(-.287f,i*.1f,.287f,i*.1f,.187f,Sky,0);
                    Edge(0,0,.273f,.04f,Blue,-.11f);
                    m.Jewel(V(0,0,-.152f),.329f,Rose,true);Gleam(-.253f,.264f);break;
                case "satchel":
                    Edge(0,.186f,.188f,.05f,Plum);
                    Oval(0,-.096f,.83f,.65f,Rose);
                    Stroke(-.323f,.103f,.323f,.103f,.093f,Plum);
                    m.Jewel(V(0,-.115f,-.126f),.303f,Cream,true);break;
                case "badge":
                    for(int i=-1;i<=1;i+=2)Oval(i*.128f,-.208f,.174f,.469f,Blue,0,i*23);
                    Oval(0,.086f,.625f,.625f,Gold,-.08f);
                    Edge(0,.086f,.307f,.049f,Peach,-.127f);
                    m.Jewel(V(0,.086f,-.169f),.438f,Rose);break;
                case "paper":
                    for(int i=0;i<7;i++)
                        Stroke(-.26f,.34f-i*.11f,.26f,.34f-i*.11f,.184f,Cream,0);
                    Stroke(-.19f,.22f,.19f,.22f,.05f,Blue);
                    Stroke(-.19f,.06f,.07f,.06f,.05f,Blue);
                    m.Jewel(V(.108f,-.121f,-.109f),.206f,Gold);break;
                case "clock":
                    Oval(0,-.04f,.75f,.75f,Cream);Edge(0,-.04f,.374f,.055f,Blue);
                    Oval(-.29f,.314f,.336f,.164f,Peach,0,32);Oval(.29f,.314f,.336f,.164f,Peach,0,-32);
                    Stroke(0,.229f,0,-.04f,.08f,Indigo);Stroke(0,-.04f,.205f,-.144f,.08f,Indigo);
                    Dot(0,-.04f,.126f,Rose);break;
                case "bread":
                    Oval(0,0,1.06f,.42f,Wood,0,32,.28f);
                    Oval(0,.034f,1.04f,.37f,Peach,-.065f,32,.23f);
                    for(int i=-1;i<2;i++)Oval(i*.213f-.02f,i*.134f+.07f,.071f,.27f,Cream,-.175f,61,.04f);
                    break;
                case "vault":
                    for(int i=0;i<4;i++)
                    {
                        float y=-.30f+.194f*i;
                        Oval(0,y,.91f-.09f*i,.25f,i==3?Red:i%2==1?Wood:Peach,0,0,.29f);
                        if(i<3)Oval(0,y,.183f,.056f,Cocoa,-.142f);
                    }
                    break;
                case "flask":
                    Oval(0,.12f,.284f,.66f,Blue);Oval(0,.384f,.44f,.133f,Sky,-.06f);
                    Oval(0,-.169f,.75f,.6f,Blue);Oval(0,-.222f,.623f,.409f,Mint,-.06f);
                    Dot(-.124f,-.152f,.117f,Cream);Dot(.052f,.056f,.095f,Sky);Dot(.26f,.207f,.119f,Rose);break;
                case "pie":
                    Oval(0,0,.93f,.82f,Wood);Oval(0,0,.827f,.712f,Red,-.053f);
                    for(int a=-1;a<=1;a+=2)for(int i=-1;i<2;i++)Oval(i*.189f,-i*a*.156f,i==0?.82f:.589f,.082f,Gold,-.142f,42*a,.057f);
                    break;
                case "clover":
                    Stroke(0,.02f,-.24f,-.44f,.066f,Teal,0);
                    for(int i=0;i<4;i++)
                    {
                        float t=i*Mathf.PI/2;
                        m.Jewel(V(.227f*Mathf.Sin(t),.227f*Mathf.Cos(t),-.063f),.419f,i%2==0?Green:Teal,true,-i*90);
                    }
                    Dot(0,0,.173f,Gold);break;
                case "candy":
                    for(int i=-1;i<=1;i+=2)
                    {
                        Oval(i*.369f,.09f,.235f,.32f,Sky,.04f,-i*37);
                        Oval(i*.369f,-.09f,.235f,.32f,Blue,.04f,i*37);
                    }
                    Oval(0,0,.59f,.59f,Rose,0,0,.29f);
                    Oval(0,0,.128f,.561f,Cream,-.136f,-31,.04f);Gleam(-.146f,.134f);break;
                case "cake":
                    m.Drum(V(0,-.14f),.355f,.474f,Wood,1.1f);
                    m.Ring(V(0,-.17f),.375f,.06f,Rose);
                    m.Orb(V(0,.104f),V(.87f,.242f,.833f),Cream);
                    for(int i=-2;i<=2;i++)Dot(i*.152f,.113f,.168f,Cream,-.36f+.031f*i*i);
                    Dot(0,.288f,.239f,Red);Oval(.085f,.411f,.177f,.074f,Green,-.14f,30);break;
                case "note":
                    Oval(-.285f,-.252f,.36f,.271f,Plum,0,23);Oval(.221f,-.14f,.36f,.271f,Plum,0,23);
                    Stroke(-.15f,-.23f,-.15f,.293f,.10f,Plum);Stroke(.36f,-.117f,.36f,.403f,.10f,Plum);
                    Stroke(-.18f,.26f,.39f,.376f,.159f,Indigo,-.14f);break;
                case "shoe":
                    Oval(0,-.19f,.97f,.336f,Rose,0,-4);Oval(-.228f,.026f,.464f,.581f,Rose);
                    Oval(0,-.315f,.959f,.129f,Blue,-.071f,-4);
                    for(int i=0;i<3;i++)Oval(-.105f+i*.066f,.193f-i*.124f,.25f,.073f,Cream,-.109f,25);
                    break;
                case "mirror":
                    Oval(0,-.254f,.145f,.49f,Wood);Oval(0,.119f,.59f,.672f,Sky);
                    Edge(0,.119f,.303f,.062f,Gold,-.057f,1.09f);Gleam(-.115f,.243f);
                    m.Jewel(V(0,-.236f,-.133f),.216f,Rose,true);break;
                case "berry":
                    Oval(0,.033f,.757f,.647f,Red,0,0,.288f);Oval(0,-.129f,.587f,.632f,Red,0,0,.28f);
                    for(int i=-1;i<2;i++)Oval(i*.131f,.31f,.154f,.348f,Green,-.10f,-i*48);
                    for(int i=-1;i<2;i++)Dot(.171f*i,.053f,.058f,Cream,-.152f);
                    Dot(.108f,-.151f,.058f,Cream,-.152f);Dot(-.108f,-.151f,.058f,Cream,-.152f);break;
                case "camera":
                    Oval(0,0,1.01f,.686f,Indigo);Oval(-.217f,.263f,.324f,.205f,Rose,.01f);
                    Edge(0,0,.257f,.051f,Cream);Oval(0,0,.415f,.415f,Blue,-.1f);Gleam(-.081f,.081f);
                    Dot(.342f,.123f,.092f,Gold);break;
                case "paw":
                    Oval(0,-.176f,.63f,.494f,Wood);for(int i=-1;i<=1;i++)Oval(.288f*i,i==0?.279f:.157f,.231f,.298f,Wood,0,-i*23);
                    m.Jewel(V(0,-.153f,-.075f),.31f,Cream,true);break;
                case "candle":
                    m.Drum(V(0,-.108f),.184f,.617f,Rose);m.Ring(V(0,-.356f),.234f,.069f,Gold);
                    Oval(0,.35f,.206f,.317f,Peach,0,-15);Oval(0,.321f,.119f,.174f,Gold,-.078f);
                    for(int i=0;i<3;i++)Stroke(-.145f,-.31f+i*.161f,.145f,-.19f+i*.161f,.064f,Cream,-.177f);
                    break;
                case "stamp":
                    Oval(0,.168f,.42f,.594f,Wood);Oval(0,.26f,.544f,.38f,Red,-.031f);
                    m.Drum(V(0,-.205f),.391f,.232f,Peach);m.Drum(V(0,-.346f),.406f,.101f,Red);
                    m.Jewel(V(0,.24f,-.13f),.235f,Cream);break;
                case "letter":
                    Oval(0,0,.95f,.626f,Blue);Oval(0,-.047f,.904f,.482f,Sky,-.06f);
                    for(int i=-1;i<=1;i+=2)Stroke(i*.397f,.186f,0,-.064f,.066f,Cream,-.13f);
                    m.Jewel(V(0,-.019f,-.19f),.312f,Red,true);break;
                case "bubble":
                    Oval(-.103f,-.102f,.653f,.653f,Sky);Edge(-.103f,-.102f,.315f,.038f,Blue);Gleam(-.219f,.03f);
                    Dot(.251f,.238f,.347f,Lilac,0);Gleam(.208f,.303f);Dot(.386f,-.124f,.159f,Mint);break;
                case "case":
                    Oval(0,0,.918f,.749f,Gold);Oval(0,0,.81f,.641f,Rose,-.043f);
                    Stroke(-.402f,.026f,.402f,.026f,.068f,Gold,-.121f);
                    m.Jewel(V(0,0,-.162f),.389f,Cream,true);m.Jewel(V(0,0,-.206f),.277f,Red,true);break;
                case "flower":
                    m.Flower(o,.853f,Rose);Dot(-.036f,.031f,.094f,Cream,-.25f);break;
                case "gem":
                    Oval(-.168f,-.071f,.586f,.586f,Blue);Edge(-.168f,-.071f,.292f,.033f,Sky);Gleam(-.26f,.019f);
                    m.Jewel(V(.189f,.12f,-.172f),.65f,Peach);m.Jewel(V(.189f,.12f,-.219f),.49f,Gold);break;
                case "broccoli":
                    Oval(0,-.119f,.213f,.679f,Green);for(int i=-1;i<=1;i+=2)Stroke(i*.285f,.125f,0,-.231f,.135f,Green,0);
                    for(int i=-1;i<=1;i++)Dot(i*.256f,i==0?.222f:.121f,.423f,i==0?Green:Teal,-.023f);
                    Dot(.065f,.126f,.315f,Hex("3d9c32"),-.165f);break;
                case "cup":
                    Edge(.29f,-.018f,.188f,.061f,Blue,0);
                    m.Drum(V(-.056f,-.016f),.257f,.554f,Sky,1.37f);
                    m.Ring(V(-.056f,.255f),.344f,.035f,Blue);m.Jewel(V(-.056f,-.016f,-.324f),.302f,Rose,true);
                    Oval(-.041f,-.29f,.876f,.117f,Blue,.016f);break;
                case "heart":m.Jewel(o,.887f,Rose,true);Gleam(-.219f,.206f);break;
                case "star":m.Jewel(o,.99f,Gold);m.Jewel(V(0,0,-.071f),.656f,Peach);break;
                case "ball":
                    Oval(0,0,.837f,.837f,Peach);Edge(0,0,.399f,.034f,Cocoa);
                    Edge(0,0,.149f,.027f,Cocoa,-.095f,2.54f);Stroke(-.381f,0,.381f,0,.049f,Cocoa);break;
                case "book":
                    for(int i=-1;i<2;i+=2)
                    {
                        Oval(i*.217f,.003f,.465f,.752f,Teal,0,-i*13);Oval(i*.198f,.038f,.344f,.603f,Cream,-.054f,-i*13);
                        for(int r=0;r<3;r++)Oval(i*.198f,.139f-.133f*r,.226f,.042f,Blue,-.119f,i*7,.03f);
                    }
                    break;
                case "moon":
                    for(int i=0;i<13;i++)
                    {
                        float angle=(i-6)*.314f;
                        Dot(.097f-.346f*Mathf.Cos(angle),-.343f*Mathf.Sin(angle),.383f-Mathf.Abs(6-i)*.052f,Gold,0);
                    }
                    m.Jewel(V(.183f,.143f),.374f,Indigo);break;
                case "drop":
                    Oval(0,-.118f,.686f,.675f,Blue);Oval(0,.072f,.42f,.713f,Blue);Dot(0,.383f,.141f,Sky);
                    Gleam(-.185f,.02f);break;
                case "sun":
                    for(int i=0;i<8;i++)
                    {
                        float a=i*Mathf.PI/4;
                        Oval(.38f*Mathf.Sin(a),.38f*Mathf.Cos(a),.091f,.195f,Peach,0,-45*i);
                    }
                    Oval(0,0,.553f,.553f,Gold);break;
                case "leaf":
                    Oval(0,0,.605f,.962f,Green,0,-40);Stroke(-.37f,-.43f,.246f,.267f,.062f,Teal);
                    Stroke(0,0,.293f,-.02f,.061f,Teal);Stroke(-.083f,-.13f,-.146f,.198f,.05f,Teal);break;
                case "key":
                    Edge(.19f,.196f,.202f,.066f,Peach,0);Stroke(.059f,.057f,-.364f,-.365f,.127f,Gold,0);
                    Stroke(-.356f,-.341f,-.23f,-.46f,.103f,Peach,0);Stroke(-.222f,-.18f,-.086f,-.319f,.086f,Peach,0);break;
                case "ribbon":
                    for(int i=-1;i<=1;i+=2){Oval(i*.169f,-.167f,.192f,.553f,Red,.025f,i*30);Oval(i*.263f,.103f,.469f,.389f,Rose,0,i*31);}
                    Dot(0,.04f,.261f,Gold);break;
                case "cloud":
                    for(int i=-1;i<=1;i++)Oval(i*.25f,i==0?.082f:-.037f,.476f,.485f,Sky);
                    for(int i=-1;i<=1;i++)Oval(i*.243f,-.36f,.089f,.164f,Blue,0,-21);
                    break;
                case "bell":
                    Edge(0,.366f,.083f,.035f,Wood,0);Oval(0,.057f,.676f,.68f,Gold);
                    Oval(0,-.192f,.863f,.18f,Peach,-.045f);Dot(0,-.317f,.224f,Red);Gleam(-.16f,.185f);break;
                case "pencil":
                    Stroke(-.279f,-.303f,.29f,.331f,.25f,Peach,0);Oval(.274f,.307f,.294f,.204f,Rose,0,46);
                    Oval(-.328f,-.369f,.113f,.206f,Indigo,0,-42);Stroke(-.265f,-.242f,.153f,.236f,.047f,Gold,-.136f);break;
                case "ear":
                    Edge(0,.077f,.302f,.085f,Peach,0,1.078f);Oval(-.123f,-.228f,.359f,.475f,Peach);
                    Edge(0,.086f,.129f,.052f,Rose,-.078f);Dot(-.113f,-.284f,.128f,Gold);break;
                case "flag":
                    Stroke(-.285f,-.43f,-.285f,.414f,.099f,Wood,0);Oval(.037f,.169f,.769f,.438f,Red);m.Jewel(V(.017f,.166f,-.103f),.324f,Gold);break;
                case "butterfly":
                    for(int i=-1;i<=1;i+=2){Oval(i*.224f,.143f,.381f,.55f,Lilac,0,-i*37);Oval(i*.214f,-.167f,.341f,.407f,Rose,0,i*28);Dot(i*.281f,.188f,.142f,Cream);}
                    Oval(0,0,.164f,.527f,Plum,-.131f);Dot(0,.245f,.181f,Gold);break;
                default:throw new ArgumentOutOfRangeException(nameof(id));
            }
        }
    }
}
