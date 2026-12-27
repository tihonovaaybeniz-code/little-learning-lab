using System;
using System.IO;
using System.Collections.Generic;
using UnityEngine;

namespace Firefly.EditorTools
{
    // 只运行玩法和存档逻辑，不创建摄像机，不读取玩家数据。
    public static class RulesCheck
    {
        static void Require(bool ok, string message)
        {
            if(!ok) throw new InvalidDataException(message);
        }

        public static void Run()
        {
            var book=StoryCatalog.Load();
            Require(book.chapters.Length==52 && book.pages.Length==20, "章节或分页不完整");
            var modes=new HashSet<string>();
            var toys=new HashSet<string>();
            int count=0, presses=0;
            foreach(var c in book.chapters)
            {
                Require(book.Locate(c.id)>=0 && book.PageOf(book.Locate(c.id))>=0, c.id);
                foreach(var name in c.props)toys.Add(name);
                foreach(int route in new[]{1,2})
                foreach(bool hard in new[]{false,true})
                {
                    int at=0, scenes=0;
                    while(at<c.acts.Length)
                    {
                        var a=c.acts[at];
                        Require(a.route==0 || a.route==route, "分路串线 "+c.id);
                        Require(++scenes<=5 && a.id!=null && a.guide!=null && a.hint!=null,c.id);
                        var round=new PlayRound(a,hard,route);
                        if(a.play!="answer" && a.play!="award")
                        {
                            modes.Add(round.Mode);
                            float clock=0f;
                            for(int step=0; step<32 && !round.Done; ++step)
                            {
                                if(round.Waiting)round.Settle();
                                for(int j=0;j<round.Count;j++)
                                {
                                    var p=round.Center(j);
                                    Require(p.x>=250 && p.x<=1350 && p.y>=253 && p.y<=674,
                                            "超出游戏区 "+c.id+" "+round.Mode);
                                    if(round.Visible(j))toys.Add(round.Toy(j,c));
                                }
                                if(round.Skill!=null && round.Skill.Signal>clock)
                                {
                                    Require(round.Select(0,clock)==PlayRound.Answer.Idle,"信号出现前可操作");
                                    clock=round.Skill.Signal+.1f;
                                }
                                int hint=round.Guide(clock);
                                Require(hint>=0 && hint<round.Count && round.Visible(hint),
                                        "提示不在可用范围 "+c.id+" "+round.Mode);
                                var reply=round.Select(hint,clock);
                                Require(reply!=PlayRound.Answer.Again && reply!=PlayRound.Answer.Idle,
                                        "提示无效 "+c.id+" "+round.Mode+" 第"+step+"次");
                                clock+=.3f;
                                ++presses;
                            }
                            Require(round.Done && round.Select(0,100)==PlayRound.Answer.Idle,
                                    "完成后重复领奖 "+c.id);
                        }
                        at=c.NextIndex(at,route);
                    }
                    Require(scenes==5 && c.acts[4].play=="spell" && c.acts[5].play=="award",c.id);
                    count++;
                }
            }
            Require(modes.Count==34,"未覆盖所有操作类型");
            foreach(string toy in toys)
            {
                // 道具构造器会拒绝未知名称，避免重复维护一张名称清单。
                var shape=Meadow.Shape(toy);
                Require(shape.vertexCount>0 && shape.bounds.size.sqrMagnitude>.01f,"空网格 "+toy);
                UnityEngine.Object.DestroyImmediate(shape);
            }
            string folder=Path.Combine(Path.GetTempPath(),"firefly-check-"+Guid.NewGuid().ToString("N"));
            Directory.CreateDirectory(folder);
            try
            {
                string path=Path.Combine(folder,"check.json");
                var j=new Journal(path);
                foreach(var c in book.chapters)
                {
                    Require(j.OpenChapter(c,false)==0,"重玩未从头开始");
                    j.Data.route=2;
                    j.SavePoint(c,c.acts[2]);
                    j=new Journal(path);
                    Require(j.OpenChapter(c,true)==2 && j.Data.route==2,"选择路线丢失");
                    j.SavePoint(c,c.acts[5]);
                    Require(j.Data.Recall(c.id)==2 && !j.HasPoint(c.id),"通关书签未结算");
                }
                j.Place(book.chapters[0].id,2);
                j.Commit();
                File.WriteAllText(path,"{");
                j=new Journal(path);
                Require(j.Data.awards.Count==52 && j.Data.decor.Count==1,"存档备份恢复失败");
            }
            finally { Directory.Delete(folder,true); }
            Debug.Log($"FIREFLY_RULES_OK routes={count} modes={modes.Count} actions={presses} toys={toys.Count}");
        }

        public static void Audio()
        {
            var keys=new HashSet<string>();
            foreach(var c in StoryCatalog.Load().chapters)
            foreach(var a in c.acts)
            {
                keys.Add(a.guide); keys.Add(a.hint);
                if(a.steps!=null)foreach(var k in a.steps)keys.Add(k);
            }
            for(int i=0;i<4;i++)keys.Add($"line{i:D3}");
            foreach(var k in keys)
            {
                var clip=Resources.Load<AudioClip>("Voices/"+k);
                Require(clip!=null && clip.length>.1f && clip.frequency==24000,"台词缺失 "+k);
            }
            Require(keys.Count==354,"台词数量变化");
            Debug.Log("FIREFLY_AUDIO_OK "+keys.Count);
        }
    }
}
