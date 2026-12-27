using System.Collections.Generic;
using System.IO;
using UnityEngine;

namespace Firefly
{
    public sealed partial class FireflyTheatre : MonoBehaviour
    {
        enum Page { Lobby, Scene, Album, Closet, Encore }
        enum Overlay { None, Settings, Exit, Rest }
        Page page;
        Overlay popup;
        Frame frame;
        Rect screen;
        int w,h;
        StoryCatalog book;
        Chapter chapter;
        Act act;
        PlayRound turn;
        Journal journal;
        Progress Data => journal.Data;
        Meadow art;
        Voices voices;
        int section, episode, at, wrong;
        float age, idle, clock, settle, advance, tip, tick, saved;
        bool waiting, suspended;
        Outfit costume;
        string message="";
        float messageTime;
        readonly string[] seasons={"花园初醒","海边夏日","秋天的书屋","冬夜灯会"};

        void Awake()
        {
            Application.targetFrameRate=60;
            Input.simulateMouseWithTouches=false;
            Screen.sleepTimeout=SleepTimeout.SystemSetting;
            book=StoryCatalog.Load();
            journal=new Journal(Path.Combine(Application.persistentDataPath,"firefly-01.json"));
            font=Resources.Load<Font>("Rounded");
            art=new Meadow(transform);
            voices=new Voices(gameObject,Data);
            section=book.PageOf(Mathf.Max(0,journal.LastChapter(book)));
            Data.visits++;
            journal.Commit();
            Fit();
            Open(Page.Lobby);
            if(journal.TimeUp) Show(Overlay.Rest);
        }

        void Fit()
        {
            screen=Screen.safeArea;
            w=Screen.width;h=Screen.height;
            frame=new Frame(screen);
            art.Fit(frame);
            DropInput();
        }

        int encoreStep;
        bool echoDone => encoreStep>=book.firstSeason.encore.bells.Length;

        Chapter EchoAt(int step) => book.chapters[book.Locate(book.firstSeason.encore.bells[step])];

        void ListenBack()
        {
            if(echoDone)voices.Cue("line001");
            else
            {
                var story=EchoAt(encoreStep);
                var chosen=story.Response(Data.Recall(story.id));
                voices.Cue(chosen?.guide ?? story.Answer.guide);
            }
        }

        bool InStory => page==Page.Scene || page==Page.Encore;

        void Open(Page next)
        {
            if(next==Page.Encore && journal.TimeUp){Show(Overlay.Rest);return;}
            DropInput();
            page=next;popup=Overlay.None;
            turn=null;act=null;
            tip=advance=settle=messageTime=0;
            waiting=false;
            age=idle=0;
            voices.Stop();
            if(next==Page.Closet)costume=Data.Look;
            if(next==Page.Lobby)voices.Cue("line000");
            if(next==Page.Encore){encoreStep=0;ListenBack();}
            Layout();
        }

        void StartStory(int n, bool resume=true)
        {
            if(n<0 || n>=book.chapters.Length)return;
            if(journal.TimeUp){Show(Overlay.Rest);return;}
            episode=n;
            chapter=book.chapters[n];
            section=book.PageOf(n);
            Enter(journal.OpenChapter(chapter,resume));
        }

        void Enter(int index)
        {
            DropInput();
            page=Page.Scene;
            popup=Overlay.None;
            at=index;
            turn=new PlayRound(chapter.acts[at],Data.exploration,Data.route);
            act=turn.Act;
            age=idle=tip=advance=settle=messageTime=0;
            wrong=0;
            waiting=false;
            journal.SavePoint(chapter,act);
            Layout();
            Read();
            if(act.play=="award")voices.Effect("snap");
        }

        void Read()
        {
            if(page!=Page.Scene)return;
            if(act.play=="answer")voices.Cue(act.guide,act.hint,act.steps[0],act.steps[1]);
            else if(act.play=="award" || act.hint==act.guide)voices.Cue(act.guide);
            else voices.Cue(act.guide,act.hint);
        }

        void Show(Overlay value)
        {
            DropInput();
            popup=value;
            if(value==Overlay.None)
            {
                journal.Commit();
                if(journal.TimeUp && InStory)popup=Overlay.Rest;
            }
            voices.Freeze(popup!=Overlay.None);
            Layout();
        }

        void Return()
        {
            if(popup==Overlay.Rest){Open(Page.Lobby);return;}
            if(popup!=Overlay.None){Show(Overlay.None);return;}
            if(page==Page.Lobby)Show(Overlay.Exit);
            else Open(Page.Lobby);
        }

        void Hint()
        {
            if(turn==null || turn.Done)return;
            idle=0;tip=4.4f;
            voices.Cue(act.hint);
            Layout();
        }

        void Toast(string text)
        {
            message=text;messageTime=1.8f;
        }

        void Select(int id)
        {
            if(waiting || turn==null || popup!=Overlay.None)return;
            if(act.play=="answer")
            {
                if(id!=0 && id!=1)return;
                Data.route=id+1;Data.restSlot=id;
                voices.Effect("pop");
                Enter(chapter.NextIndex(at,Data.route));
                return;
            }
            var reply=turn.Select(id,age);
            if(reply==PlayRound.Answer.Idle)return;
            idle=0;
            if(reply==PlayRound.Answer.Again)
            {
                ++wrong;
                voices.Effect("soft");
                if(wrong>=2){tip=4.8f;voices.Cue(act.hint);}
                else if(!voices.Speaking)voices.Cue("line002");
            }
            else
            {
                wrong=0;
                voices.Effect(reply==PlayRound.Answer.Done?"snap":"pop");
            }
            if(turn.Waiting)settle=.68f;
            if(reply==PlayRound.Answer.Done)
            {
                waiting=true;
                advance=Data.calm ? .64f : 1.0f;
                if(!voices.Speaking && Data.voices)
                {
                    voices.Cue("line001");
                    advance=Mathf.Max(advance,voices.Remaining);
                }
                DropInput();
            }
            Layout();
        }

        void Update()
        {
            if(suspended)return;
            if(screen!=Screen.safeArea || w!=Screen.width || h!=Screen.height){Fit();Layout();}
            float dt=Mathf.Min(.08f,Time.unscaledDeltaTime);
            if(Input.GetKeyDown(KeyCode.Escape)){Return();return;}
            if(messageTime>0)messageTime-=dt;
            if(popup==Overlay.None)
            {
                clock+=dt;
                age+=dt;
                idle+=dt;
                // 故事与回声共用家长设置的时长，暂停时冻结倒计时和旁白。
                if(InStory)
                {
                    tick+=dt;
                    if(tick>=1)
                    {
                        journal.CheckDay();
                        tick-=1;Data.seconds++;
                        if(++saved>=12){saved=0;journal.Commit();}
                        if(journal.TimeUp){Show(Overlay.Rest);return;}
                    }
                    if(tip>0 && (tip-=dt)<=0)Layout();
                }
                if(page==Page.Scene)
                {
                    if(settle>0 && (settle-=dt)<=0){turn.Settle();Layout();}
                    if(waiting && (advance-=dt)<=0)
                    {
                        Enter(chapter.NextIndex(at,Data.route));
                        return;
                    }
                    if(!waiting && act.play!="answer" && act.play!="award" && idle>(Data.exploration?10:6))
                    {
                        idle=0;
                        tip=4;
                        Layout();
                    }
                    // 等待类玩法需要在计时器到点时再次启用相应的提示。
                    if(turn.Skill!=null && age-dt<turn.Skill.Signal && age>=turn.Skill.Signal)Layout();
                }
                voices.Tick();
            }
            InputFrame(dt);
            art.Tick(clock,Data.calm,voices.Speaking && popup==Overlay.None);
        }

        void OnApplicationPause(bool value)
        {
            if(journal==null)return;
            suspended=value;
            DropInput();
            journal.CheckDay();
            if(value)journal.Commit();
            voices.Freeze(value || popup!=Overlay.None);
        }

        void OnApplicationFocus(bool focus)
        {
            if(!focus)DropInput();
        }

        void OnApplicationQuit(){journal?.Commit();}
        void OnDestroy()
        {
            voices?.Stop();
            art?.Dispose();
        }
    }
}
