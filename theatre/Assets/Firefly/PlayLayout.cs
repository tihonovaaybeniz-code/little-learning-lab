using System.Collections.Generic;
using UnityEngine;
using static Firefly.SugarMesh;
using Move = Firefly.Meadow.Move;

namespace Firefly
{
    public sealed partial class FireflyTheatre
    {
        static readonly Color Ink=Hex("65372e"), Milk=Hex("fffae4"), Jade=Hex("147c72"),
            Coral=Hex("d8483d"), Violet=Hex("65569c"), Honey=Hex("ffd477");
        readonly List<ButtonSpec> controls=new List<ButtonSpec>();
        readonly List<Caption> text=new List<Caption>();
        int albumCard=-1;
        Font font;
        GUIStyle type;
        struct ButtonSpec
        {
            public Rect box;
            public string key, title;
            public Color face;
            public int size;
        }
        struct Caption
        {
            public Rect box;
            public string title;
            public int size;
            public Color ink, panel;
        }

        static Rect Box(float x,float y,float w,float h)=>new Rect(x-w/2,y-h/2,w,h);
        void ButtonAt(string id,float x,float y,float width,float height,string label,Color color,int size=34)
        {
            controls.Add(new ButtonSpec{box=Box(x,y,width,height),key=id,title=label,face=color,size=size});
        }
        void Label(string title,float x,float y,float w,float h,int size,Color color,Color face)
        {
            text.Add(new Caption{box=Box(x,y,w,h),title=title,size=size,ink=color,panel=face});
        }

        void Layout()
        {
            controls.Clear();
            text.Clear();
            var info=book.pages[section];
            int season=info.first/13;
            art.Clear(season);
            if(popup!=Overlay.None){Dialog();return;}
            ButtonAt("back",110,77,153,80,page==Page.Lobby?"退出":"返回",Milk);
            ButtonAt("settings",1491,77,151,80,"设置",Milk);
            switch(page)
            {
                case Page.Lobby:
                case Page.Album: Library(info,season); break;
                case Page.Closet: Closet();break;
                case Page.Encore: Encore();break;
                case Page.Scene: Learning();break;
            }
        }

        void Library(StoryCatalog.Page group,int season)
        {
            bool album=page==Page.Album;
            Label(album?"我的四季礼物":"萤火剧场",800,80,470,111,album?54:68,Ink,Milk);
            if(!album && book.EncoreReady(Data))ButtonAt("encore",342,78,250,79,"萤火回声",Violet,32);
            if(!album)Label("已收集  "+Data.awards.Count+" / 52",1259,76,261,68,28,Jade,Milk);
            for(int i=0;i<4;i++)
                ButtonAt("season-"+i,437+i*242,200,215,74,seasons[i],i==season?Jade:Milk,31);
            if(section>0)ButtonAt("left",103,451,131,100,"上一页",Milk,29);
            if(section+1<book.pages.Length)ButtonAt("right",1497,451,131,100,"下一页",Milk,29);
            for(int i=0;i<group.count;i++)
            {
                int pos=group.first+i;
                var c=book.chapters[pos];
                bool earned=Data.awards.Contains(c.id);
                float x=800+(i-(group.count-1)*.5f)*390;
                float y=album?395:431;
                var tone=earned?Jade:(journal.HasPoint(c.id)?Coral:Milk);
                string title=c.title;
                art.Add("base/"+(albumCard==pos && album?3:earned?2:0),x,y,album?229:309,105);
                if(album && !earned)art.Add("key",x,y,132,-45,Move.None,31);
                else art.Add(album?c.giftMesh:c.props[(pos/3)%3],x,y,album?152:209,-28,Move.Float,0,i);
                if(earned)art.Add("shine",x+111,y-86,56,-119,Move.Float);
                string id=(album?"gift-":"story-")+pos;
                ButtonAt(id,x,y,322,album?239:316,"",Color.clear);
                if(!album)
                {
                    string state=journal.HasPoint(c.id)?"继续":earned?"再玩":"开始";
                    ButtonAt(id,x,639,347,94,title,tone,36);
                    Label((pos+1)+"  ·  "+state,x,275,155,53,24,Jade,Milk);
                }
                else Label(title,x,545,322,65,30,Ink,Milk);
            }
            if(album)
            {
                for(int i=0;i<3;i++)
                {
                    float x=596+i*204;
                    art.Add("base/2",x,692,150,110);
                    var item=Data.decor.Find(d=>d.slot==i);
                    int n=item==null?-1:book.Locate(item.gift);
                    if(n>=0)art.Add(book.chapters[n].giftMesh,x,690,101,-29,Move.Float);
                    else Label("+",x,692,70,70,42,Jade,Color.clear);
                    if(albumCard>=0)art.Add("halo",x,692,166,-112,Move.Hint);
                    ButtonAt("slot-"+i,x,692,184,174,"",Color.clear);
                }
                Label("挑一件礼物，放到下面的圆盘里",800,821,635,62,27,Ink,Milk);
            }
            else
            {
                ButtonAt("album",411,792,263,98,"礼物架",Jade);
                ButtonAt("closet",1189,792,263,98,"换装间",Coral);
                Label((section%5+1)+" / 5",800,796,190,69,33,Ink,Milk);
                art.Host(157,727,193,Data.Look,false);
            }
        }

        void Encore()
        {
            var memory=book.firstSeason.encore;
            Label(memory.title,800,95,545,100,54,Ink,Milk);
            Label(echoDone?memory.closing:memory.opening,800,206,1170,86,38,Ink,Milk);
            for(int slot=0;slot<5;slot++)
            {
                int i=(slot*3+2)%5;
                float x=282+259*slot, y=474+((slot%2)*2-1)*46;
                art.Add("base/"+(i<encoreStep?2:0),x,y,212,106);
                var entry=EchoAt(i);
                art.Add(entry.giftMesh,x,y,144,-18,i<encoreStep?Move.Bounce:Move.Float,0,i);
                if(i==encoreStep && tip>0)art.Add("halo",x,y,234,-110,Move.Hint);
                if(i>=encoreStep)ButtonAt("memory-"+i,x,y,236,249,"",Color.clear);
                Label(entry.title,x,y+153,247,54,24,Ink,Milk);
            }
            if(echoDone)ButtonAt("home",800,802,388,92,"回到故事书",Coral);
            else
            {
                var saved=EchoAt(encoreStep);
                Label(saved.Response(Data.Recall(saved.id))?.reprise ?? saved.Answer.line,710,796,1040,88,35,Ink,Milk);
                ButtonAt("hear",1370,796,234,95,"再听听",Jade);
            }
        }

        void Closet()
        {
            Label("给小萤换装",800,96,535,112,54,Ink,Milk);
            art.Host(549,458,436,costume,true);
            for(int i=0;i<3;i++)
            {
                string name=new[]{"帽子","外套","花扣"}[i];
                ButtonAt("color-"+i,1087,304+151*i,413,109,name+"   "+(costume.Part(i)+1)+" / 3",
                         i==0?Jade:i==1?Coral:Violet,39);
            }
            ButtonAt("home",800,781,324,95,"穿好了",Jade,40);
        }

        void Learning()
        {
            Label(chapter.title+"  ·  "+chapter.guest,800,64,639,82,40,Ink,Milk);
            ButtonAt("recite",1288,77,175,80,"再听听",Jade,31);
            if(act.play=="award")
            {
                Label(act.line,800,176,1192,90,38,Ink,Milk);
                art.Add("base/2",800,441,352,97);
                art.Add(chapter.giftMesh,800,441,235,-60,Move.Bounce);
                art.Host(432,453,285,Data.Look,true);
                for(int i=0;i<6;i++)
                {
                    float a=(i+.33f)*Mathf.PI/3;
                    art.Add("shine",800+242*Mathf.Cos(a),445+194*Mathf.Sin(a),43,-112,Move.Float,0,i);
                }
                Label("收到了  "+chapter.gift,800,678,700,73,33,Jade,Milk);
                ButtonAt("again",429,794,247,95,"再玩一次",Milk);
                ButtonAt("home",763,794,272,95,"故事书",Milk);
                ButtonAt("next",1140,794,342,95,episode==book.chapters.Length-1?"看礼物":"下一个故事",Coral);
                return;
            }
            if(act.play=="answer")
            {
                Label(act.line,800,202,1260,116,41,Ink,Milk);
                for(int i=0;i<2;i++)
                {
                    float x=559+i*482;
                    art.Add("base/0",x,440,312,140);
                    art.Add(act.items[i],x,441,218,-37,Move.Float,0,i);
                    ButtonAt("@"+i,x,437,369,327,"",Color.clear);
                    ButtonAt("@"+i,x,671,358,104,act.options[i],i==0?Jade:Coral,39);
                }
                art.Host(212,568,218,Data.Look,true);
                Label(act.caption,800,800,778,78,35,Ink,Milk);
                return;
            }
            art.Host(178,530,219,Data.Look,true);
            bool sample=turn.Mode=="mosaic" || turn.Mode=="score" || turn.Mode=="seek";
            if(sample)
            {
                string order=turn.Mode=="score"?act.order:turn.Mode=="mosaic"?"012":turn.Board.Sample.ToString();
                for(int j=0;j<order.Length;j++)
                {
                    float x=800+102*(j-.5f*(order.Length-1));
                    art.Add("base/0",x,171,87,95);
                    art.Add(chapter.props[order[j]-'0'],x,170,62,-17);
                    if(turn.Mode=="score" && j==turn.Step)art.Add("halo",x,171,93,-44,Move.Hint);
                }
            }
            else if(act.line!=act.caption)Label(act.line,800,164,1095,79,34,Ink,Milk);
            else Label(chapter.guest+"的小请求",800,164,468,76,34,Jade,Milk);

            for(int i=0;i<turn.Count;i++)PieceAt(i);
            string caption=waiting?"完成啦！":act.caption;
            Label(caption,800,805,1030,109,37,Ink,Milk);
            Label(Mathf.Min(turn.Step,turn.Goal)+" / "+turn.Goal,1492,220,161,77,32,Jade,Milk);
            if(!waiting)ButtonAt("hint",1441,805,200,100,"帮帮我",Jade);
        }

        void PieceAt(int i)
        {
            if(!turn.Visible(i))return;
            Vector2 p=turn.Center(i);
            bool done=turn.Placed(i);
            bool chosen=turn.Picked==i;
            var skill=turn.Skill;
            string mode=turn.Mode;
            bool signal=mode=="bridge" || mode=="wait" || mode=="release" || mode=="track" ||
                        mode=="weave" || mode=="pass" || mode=="path" || turn.Partner!=null;
            bool hint=(signal || tip>0) && i==turn.Guide(age);
            float diameter=turn.Count>=4?183:230;
            if(mode=="lower")diameter=143;
            if(mode=="scales")diameter=277;
            if(mode=="path")diameter=155;
            bool masked=mode=="twins" && Data.exploration && !chosen && !done && turn.Board.Showing!=i && !hint;
            art.Add("base/"+(masked?1:done?2:chosen?3:0),p.x,p.y,diameter,100);
            string obj=turn.Toy(i,chapter);
            float angle=mode=="align"?skill.Angle(i)*90:0;
            Move motion=chosen?Move.Float:done?Move.None:hint?Move.Bounce:Move.None;
            if(mode=="still" && i!=turn.Guide(age) && !done)motion=Move.Sway;
            if(mode=="brake" && !done)motion=Move.Sway;
            if(mode=="scales")
            {
                int n=i==0?turn.Board.Left:turn.Board.Right;
                for(int j=0;j<n;j++)
                    art.Add(obj,p.x+((j%3)-Mathf.Min(n-1,2)*.5f)*71,p.y+(j/3)*80-(n>3?38:0),64,-25);
                Label(n.ToString(),p.x,p.y+174,99,59,32,Ink,Milk);
            }
            else if(!masked)
            {
                float ratio=.62f;
                if(mode=="bloom")ratio+=turn.Board.Warmth(i)*.061f;
                if(mode=="inflate")ratio+=turn.Step*.088f;
                if(mode=="shrink")ratio-=turn.Step*.11f;
                art.Add(obj,p.x,p.y,diameter*ratio,-25,motion,angle,i*.6f);
                if(mode=="still" && Data.calm)Label(i==turn.Guide(age)?"停":"动",p.x,p.y+143,100,57,27,Ink,Milk);
                if(mode=="align")Label(skill.Angle(i)==0?"已摆正":"转一转",p.x,p.y+156,170,64,28,Ink,Milk);
            }
            if(hint || chosen)art.Add("halo",p.x,p.y,diameter*1.11f,-120,Move.Hint);
            if(done)art.Add("shine",p.x+diameter*.35f,p.y-diameter*.34f,47,-146);
            if(!done && !waiting)ButtonAt("@"+i,p.x,p.y,diameter+22,diameter+20,"",Color.clear);
        }

        void Dialog()
        {
            if(popup==Overlay.Settings)
            {
                Label("一起玩",800,145,610,104,49,Ink,Milk);
                ButtonAt("sound",584,288,379,96,"讲故事  "+(Data.voices?"开":"关"),Data.voices?Jade:Milk);
                ButtonAt("effects",1016,288,379,96,"操作声  "+(Data.effects?"开":"关"),Data.effects?Jade:Milk);
                ButtonAt("calm",584,420,379,96,Data.calm?"减少动态":"自然动作",Milk);
                ButtonAt("difficulty",1016,420,379,96,Data.exploration?"探索模式":"轻松模式",Milk);
                ButtonAt("minutes",800,547,805,94,Data.minutes==0?"今日故事与回声  不限":"今日故事与回声  "+Data.minutes+" 分钟",Milk);
                Label("难度从下一幕起生效，进度保存在本机",800,633,863,58,26,Ink,Milk);
                ButtonAt("home",589,745,359,102,"回到故事书",Milk);
                ButtonAt("cancel",1011,745,359,102,"继续玩",Coral);
            }
            else if(popup==Overlay.Exit)
            {
                Label("要离开萤火剧场吗？",800,353,795,153,50,Ink,Milk);
                ButtonAt("leave",588,557,340,103,"退出",Milk);
                ButtonAt("cancel",1012,557,340,103,"继续玩",Jade);
            }
            else
            {
                Label("今天到这里，休息一下吧。",800,408,878,135,48,Ink,Milk);
                ButtonAt("home",800,594,368,105,"回到故事书",Jade);
            }
        }

        static void Surface(Rect r,Color c,float radius)
        {
            GUI.DrawTexture(r,Texture2D.whiteTexture,ScaleMode.StretchToFill,true,0,c,0f,radius);
        }

        void Typeset(Rect r,string title,int size,Color ink)
        {
            if(string.IsNullOrEmpty(title))return;
            type.fontSize=size;
            type.normal.textColor=ink;
            var value=new GUIContent(title);
            float width=type.CalcSize(value).x;
            if(width>r.width-23)type.fontSize=Mathf.Max(18,(int)(size*(r.width-23)/width));
            GUI.Label(r,value,type);
        }

        void OnGUI()
        {
            if(Event.current.type!=EventType.Repaint || font==null || art==null)return;
            type??=new GUIStyle{font=font,alignment=TextAnchor.MiddleCenter,wordWrap=false,clipping=TextClipping.Clip};
            Matrix4x4 matrix=GUI.matrix;
            Vector2 atScreen=frame.ScreenPoint(Vector2.zero);
            GUI.matrix=Matrix4x4.TRS(new Vector3(atScreen.x,Screen.height-atScreen.y,0),Quaternion.identity,
                                     Vector3.one*frame.Scale);
            foreach(var c in text)
            {
                if(c.panel.a>0)Surface(c.box,c.panel,c.box.height*.47f);
                Typeset(c.box,c.title,c.size,c.ink);
            }
            foreach(var b in controls)
            {
                if(b.face.a<=0)continue;
                Rect r=b.box;
                float radius=r.height*.44f;
                Rect foot=r;foot.y+=7;
                Surface(foot,Hex("9e5741"),radius);
                if(key==b.key)r.y+=5;
                Surface(r,Milk,radius);
                Rect inset=new Rect(r.x+4,r.y+4,r.width-8,r.height-8);
                Surface(inset,b.face,radius-4);
                Typeset(r,b.title,b.size,b.face==Milk?Ink:Color.white);
            }
            if(messageTime>0 || journal.WriteError)
            {
                var note=Box(800,704,745,77);
                Surface(note,Violet,35);
                Typeset(note,journal.WriteError?"进度暂时无法保存，请检查剩余空间":message,29,Milk);
            }
            GUI.matrix=matrix;
        }
    }
}
