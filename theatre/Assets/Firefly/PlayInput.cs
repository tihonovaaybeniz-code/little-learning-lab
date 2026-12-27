using UnityEngine;

namespace Firefly
{
    public sealed partial class FireflyTheatre
    {
        const int NoPointer=-9;
        int pointer=NoPointer;
        float hold;
        Vector2 down,previous;
        string key="";
        bool used,dragged;

        void DropInput()
        {
            pointer=NoPointer;
            key="";
            hold=0;used=dragged=false;
        }

        string Hit(Vector2 p)
        {
            for(int n=controls.Count-1;n>=0;n--)
                if(controls[n].box.Contains(p))return controls[n].key;
            return "";
        }

        static int Piece(string id)
        {
            return id.Length==2 && id[0]=='@' ? id[1]-'0' : -1;
        }

        void Begin(Vector2 p,int id)
        {
            if(pointer!=NoPointer)return;
            string control=Hit(p);
            // 屏幕边缘的握持不锁住第二根手指。
            if(string.IsNullOrEmpty(control))return;
            pointer=id;
            key=control;
            hold=0;used=dragged=false;
            down=previous=p;
        }

        void MoveTo(Vector2 p,float dt)
        {
            if(pointer==NoPointer || waiting || Piece(key)<0 || popup!=Overlay.None)return;
            int from=Piece(key);
            hold+=dt;
            var game=turn.Skill;
            if(game!=null && game.IsPress && !used && Hit(p)==key && hold>=.38f)
            {
                // 既可长按，也可分三次轻点。长按一步后不能在抬手时额外记一次。
                Select(from);
                hold=.04f;
                dragged=true;
            }
            if(game!=null && game.Mode=="path" && !turn.Done)
            {
                if(game.Obstructed(previous,p)) {used=true;return;}
                if(used)return;
                if(!dragged && (p-down).sqrMagnitude>=24*24 && from==game.Hint(age))
                {
                    dragged=true;
                    Select(from);
                }
                if(dragged && !waiting)
                {
                    int n=game.Sweep(previous,p);
                    for(int i=0;i<n && !waiting;i++)Select(game.Hint(age));
                }
            }
            previous=p;
        }

        void End(Vector2 p)
        {
            string src=key,dst=Hit(p);
            int a=Piece(src),b=Piece(dst);
            bool consumed=used || dragged;
            DropInput();
            if(consumed || string.IsNullOrEmpty(src))return;
            if(a>=0 && b>=0 && a!=b && turn!=null && !waiting)
            {
                bool movable=turn.Skill?.IsTransfer==true || turn.Mode=="twins" ||
                             turn.Mode=="mosaic" || turn.Mode=="deliver";
                if(movable)
                {
                    if(turn.Picked!=a) Select(a);
                    if(!waiting && turn.Picked==a)Select(b);
                }
                else if(turn.Mode=="path" && a==turn.Guide(age) &&
                        !turn.Skill.Obstructed(down,p))
                {
                    Select(a);
                    if(!waiting && b==turn.Guide(age))Select(b);
                }
                return;
            }
            if(src!=dst)return;
            if(a>=0){Select(a);return;}
            Button(src);
        }

        void InputFrame(float dt)
        {
            if(Input.touchCount>0)
            {
                for(int i=0;i<Input.touchCount;i++)
                {
                    Touch e=Input.GetTouch(i);
                    Vector2 p=frame.DesignPoint(e.position);
                    if(e.phase==TouchPhase.Began)Begin(p,e.fingerId);
                    else if(e.fingerId==pointer)
                    {
                        if(e.phase==TouchPhase.Canceled)DropInput();
                        else if(e.phase==TouchPhase.Ended){End(p);return;}
                        else MoveTo(p,dt);
                    }
                }
            }
            else
            {
                if(pointer>=0)DropInput();
                Vector2 p=frame.DesignPoint(Input.mousePosition);
                if(Input.GetMouseButtonDown(0))Begin(p,-1);
                else if(pointer==-1)
                {
                    if(Input.GetMouseButtonUp(0))End(p);
                    else if(Input.GetMouseButton(0))MoveTo(p,dt);
                    else DropInput();
                }
            }
        }

        void Button(string id)
        {
            voices.Effect("tap");
            if(id.StartsWith("story-")){StartStory(int.Parse(id.Substring(6)));return;}
            if(id.StartsWith("memory-") && page==Page.Encore && !echoDone)
            {
                int selected=int.Parse(id.Substring(7));
                if(selected==encoreStep)
                {
                    tip=0;
                    encoreStep++;
                    voices.Effect("pop");
                    ListenBack();
                }
                else
                {
                    tip=4.2f;
                    voices.Effect("soft");
                    ListenBack();
                }
                Layout();
                return;
            }
            if(id.StartsWith("color-"))
            {
                int group=int.Parse(id.Substring(6));
                costume.Select(group,(costume.Part(group)+1)%3);
                journal.Remember(costume);
                Layout();
                return;
            }
            if(id.StartsWith("gift-"))
            {
                int pos=int.Parse(id.Substring(5));
                if(albumCard==pos){albumCard=-1;}
                else if(Data.awards.Contains(book.chapters[pos].id))
                {
                    albumCard=pos;
                    voices.Cue(book.chapters[pos].Response(Data.Recall(book.chapters[pos].id))?.guide);
                    Toast("选一个位置，把礼物放好");
                }
                Layout();
                return;
            }
            if(id.StartsWith("slot-"))
            {
                if(albumCard<0)Toast("先选一件收集到的礼物");
                else
                {
                    journal.Place(book.chapters[albumCard].id,int.Parse(id.Substring(5)));
                    albumCard=-1;voices.Effect("snap");Layout();
                }
                return;
            }
            if(id.StartsWith("season-"))
            {
                section=book.PageOf(int.Parse(id.Substring(7))*13);
                albumCard=-1;Layout();return;
            }
            switch(id)
            {
                case "home":Open(Page.Lobby);break;
                case "back":Return();break;
                case "settings":Show(Overlay.Settings);break;
                case "exit":Show(Overlay.Exit);break;
                case "leave":
                    journal.Commit();
                    if(journal.WriteError){Toast("没有保存成功，请稍后再试");return;}
                    voices.Stop();Application.Quit();break;
                case "cancel":Show(Overlay.None);break;
                case "left":section=Mathf.Max(0,section-1);albumCard=-1;Layout();break;
                case "right":section=Mathf.Min(book.pages.Length-1,section+1);albumCard=-1;Layout();break;
                case "recite":Read();break;
                case "again":StartStory(episode,false);break;
                case "next":if(episode+1<book.chapters.Length)StartStory(episode+1);else Open(Page.Album);break;
                case "encore":Open(Page.Encore);break;
                case "hear":ListenBack();break;
                case "closet":Open(Page.Closet);break;
                case "album":albumCard=-1;Open(Page.Album);break;
                case "hint":Hint();break;
                case "sound":
                    Data.voices=!Data.voices;
                    if(!Data.voices)voices.Stop();
                    Layout();break;
                case "effects":Data.effects=!Data.effects;Layout();break;
                case "calm":Data.calm=!Data.calm;Layout();break;
                case "difficulty":
                    Data.exploration=!Data.exploration;
                    Layout();break;
                case "minutes":Data.minutes=(Data.minutes+10)%40;Layout();break;
            }
        }
    }
}
