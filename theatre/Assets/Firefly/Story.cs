using System;
using System.Collections.Generic;
using System.IO;
using UnityEngine;

namespace Firefly
{
    [Serializable] public sealed class Act
    {
        public string id, play, guide, hint, caption;
        // line 是孩子看到的故事，caption 是手上要做的事。route=0 为公共场，1/2 为两种回应。
        public string line, order, reprise, targets;
        public string skill, outcome;
        public int[] points;
        public SpellVariant alternate;
        // 第二条分路在共同场使用自己的道具和解法，不能修改共享剧本。
        public Act Resolve(int branch)
        {
            if(branch!=2 || alternate==null || string.IsNullOrEmpty(alternate.skill))return this;
            var a=(Act)MemberwiseClone();
            a.skill=alternate.skill;a.line=alternate.line;a.caption=alternate.caption;a.guide=alternate.guide;
            a.items=alternate.items;a.options=alternate.options;a.order=alternate.order;
            a.points=alternate.points;a.outcome=alternate.outcome;
            return a;
        }
        public string[] items, options, steps;
        public int route;
        public string assist;
        public bool Interlude => play=="peek" || play=="ferry" || play=="relay";
        [NonSerialized] public int season;
    }

    [Serializable] public sealed class Chapter
    {
        public string id, title, gift, giftMesh, emblem;
        public string guest;
        public string[] partners, props;
        public int episode;
        public Act[] acts;
        public int NextIndex(int current,int route)
        {
            int next=current+1;
            while(next<acts.Length && acts[next].route!=0 && acts[next].route!=route)next++;
            return next;
        }
        public Act Answer => Array.Find(acts,a=>a.play=="answer");
        public Act Response(int route) => route==1 || route==2 ? Array.Find(acts,a=>a.route==route) : null;
    }

    [Serializable] public sealed class EncoreStory
    {
        public string title, opening, closing;
        public string[] bells;
    }

    [Serializable] public sealed class Book
    {
        public int season;
        public string title;
        public EncoreStory encore;
        public Chapter[] chapters;
    }

    // 三类配色分别保存在服饰栏位，重玩故事时保留孩子保存的造型。
    [Serializable] public struct Outfit
    {
        public int wings, skirt, brooch;
        public Outfit(int color) => wings=skirt=brooch=color;
        public void Select(int part,int tone)
        {
            if(tone<0 || tone>2)return;
            if(part==0)wings=tone;
            if(part==1)skirt=tone;
            if(part==2)brooch=tone;
        }
        public int Part(int part) => part==0?wings:part==1?skirt:brooch;
        public bool Valid => (uint)wings<=2 && (uint)skirt<=2 && (uint)brooch<=2;
        public string Code => $"{wings}{skirt}{brooch}";
    }

    [Serializable] public sealed class Bookmark
    {
        public string chapter, act;
        public int wings, route, restSlot;
        public bool heartChoice;
        public List<int> fruit;
    }

    [Serializable] public sealed class Memory
    {
        public string chapter;
        public int route;
    }

    [Serializable] public sealed class Progress
    {
        public int version = 1;
        public string chapter = "", act = "", date = "";
        public int wings, minutes, seconds, visits, route, restSlot;
        public bool voices = true, effects = true, calm;
        public bool hasOutfit, heartChoice;
        // 探索难度只影响提示节奏与候选数量。
        public bool exploration;
        public Outfit outfit;
        public Outfit Look => hasOutfit ? outfit : new Outfit(wings);
        public List<string> awards = new List<string>();
        public List<int> fruit = new List<int>();
        public List<int> recipe = new List<int>();
        public List<Decoration> decor = new List<Decoration>();
        public List<Bookmark> bookmarks = new List<Bookmark>();
        public List<Memory> memories = new List<Memory>();
        public int Recall(string id)=>memories.FindLast(m=>m.chapter==id)?.route??0;
    }

    [Serializable] public sealed class Decoration
    {
        public string gift;
        public int slot;
    }

    // 每一关记录稳定场次 ID。改顺序、补台词时不影响旧断点。
    public sealed class Journal
    {
        readonly string file;
        public Progress Data { get; private set; }
        public bool WriteError { get; private set; }
        public bool TimeUp => Data.minutes > 0 && Data.seconds >= Data.minutes * 60;
        public Journal(string file)
        {
            this.file = file;
            Data = Read(file) ?? Read(file + ".old") ?? new Progress();
            Data.wings = Mathf.Clamp(Data.wings,0,2);
            if(!Data.outfit.Valid) {Data.hasOutfit=false;Data.outfit=new Outfit(0);}
            Data.seconds=Mathf.Max(0,Data.seconds);
            Data.bookmarks ??= new List<Bookmark>();
            Data.bookmarks.RemoveAll(b=>b==null || string.IsNullOrEmpty(b.chapter) ||
                b.chapter==Data.chapter || string.IsNullOrEmpty(b.act));
            Data.fruit ??= new List<int>();
            Data.fruit.RemoveAll(i => i < 0 || i > 2);
            if (Data.fruit.Count > 3) Data.fruit.Clear();
            Data.recipe ??= new List<int>();
            if(Data.recipe.Count!=3 || Data.recipe.Exists(i=>i<0 || i>2))Data.recipe.Clear();
            Data.awards ??= new List<string>();
            Data.memories ??= new List<Memory>();
            Data.memories.RemoveAll(m=>m==null || string.IsNullOrEmpty(m.chapter) || !Data.awards.Contains(m.chapter) || (m.route!=1 && m.route!=2));
            Data.decor ??= new List<Decoration>();
            Data.decor.RemoveAll(d => d == null || !Data.awards.Contains(d.gift) || d.slot < 0 || d.slot > 2);
            if (Data.minutes != 10 && Data.minutes != 20 && Data.minutes != 30) Data.minutes = 0;
            CheckDay();
        }

        static Progress Read(string path)
        {
            if (!File.Exists(path)) return null;
            try
            {
                var p = JsonUtility.FromJson<Progress>(File.ReadAllText(path));
                return p != null && p.version == 1 && !string.IsNullOrEmpty(p.date) ? p : null;
            }
            catch (Exception ex) when (ex is IOException || ex is ArgumentException || ex is UnauthorizedAccessException)
            {
                return null;
            }
        }

        public void CheckDay()
        {
            string day = DateTime.Now.ToString("yyyy-MM-dd", System.Globalization.CultureInfo.InvariantCulture);
            if (Data.date != day) { Data.date = day; Data.seconds = 0; }
        }

        public void Commit()
        {
            try
            {
                string temp = file + ".tmp";
                File.WriteAllText(temp, JsonUtility.ToJson(Data));
                if (Read(file) != null) File.Copy(file, file+".old", true);
                if (File.Exists(file)) File.Delete(file);
                File.Move(temp, file);
                WriteError = false;
            }
            catch (Exception ex) when (ex is IOException || ex is UnauthorizedAccessException)
            {
                WriteError = true;
                Debug.LogWarning("存档暂时不可写 " + ex.GetType().Name);
            }
        }

        public bool HasPoint(string id) => id==Data.chapter || Data.bookmarks.Exists(b=>b.chapter==id);

        public int LastChapter(StoryCatalog book)
        {
            int active=book.Locate(Data.chapter);
            if(active>=0)return active;
            for(int i=Data.bookmarks.Count-1;i>=0;i--)
            {
                int next=book.Locate(Data.bookmarks[i].chapter);
                if(next>=0)return next;
            }
            return -1;
        }

        // 从单断点旧存档平滑接续。存档中的章节名始终是稳定 ID，与卡片顺序无关。
        public int OpenChapter(Chapter chapter,bool resume)
        {
            if(!string.IsNullOrEmpty(Data.chapter) && Data.chapter!=chapter.id)
            {
                Data.bookmarks.RemoveAll(b=>b.chapter==Data.chapter);
                Data.bookmarks.Add(new Bookmark {chapter=Data.chapter,act=Data.act,wings=Data.wings,
                    heartChoice=Data.heartChoice,route=Data.route,restSlot=Data.restSlot,fruit=new List<int>(Data.fruit)});
            }
            var old=Data.bookmarks.FindLast(b=>b.chapter==chapter.id);
            Data.bookmarks.RemoveAll(b=>b.chapter==chapter.id);
            string id=Data.chapter==chapter.id ? Data.act : old?.act;
            int position=resume?Array.FindIndex(chapter.acts,a=>a.id==id):0;
            if(position<=0)
            {
                Data.fruit.Clear();
                Data.heartChoice=false;
                Data.restSlot=0;
                Data.route=0;
                position=0;
            }
            else if(old!=null)
            {
                // 只有本身有选翼环节的书签才能恢复当时的剧情装扮。
                // 其他章节借用最新造型，不能把后来选好的翅膀换回旧颜色。
                if(Array.Exists(chapter.acts,a=>a.play=="wings"))Data.wings=Mathf.Clamp(old.wings,0,2);
                Data.heartChoice=old.heartChoice;
                Data.route=old.route;
                Data.restSlot=Mathf.Clamp(old.restSlot,0,2);
                Data.fruit=old.fruit??new List<int>();
                Data.fruit.RemoveAll(n=>n<0 || n>2);
                if(Data.fruit.Count>3)Data.fruit.Clear();
            }
            // 旧存档没有 route。若曾中断在缺失或相互矛盾的分支上，回到提问而非代选。
            int question=Array.FindIndex(chapter.acts,a=>a.play=="answer");
            if(question>=0 && position>question)
            {
                int required=chapter.acts[position].route;
                if((Data.route!=1 && Data.route!=2) || (required!=0 && required!=Data.route))position=question;
            }
            if(question<0 || position<=question)Data.route=0;
            Data.chapter=chapter.id;
            Data.act=chapter.acts[position].id;
            return position;
        }

        public void SavePoint(Chapter c, Act a)
        {
            Data.chapter = c.id;
            Data.act = a.id;
            if (a.play == "award")
            {
                if (!Data.awards.Contains(c.id)) Data.awards.Add(c.id);
                // 重玩中途退出仍保留上次通关回忆，只有再次领奖才替换。
                if(c.Response(Data.route)!=null)
                {
                    Data.memories.RemoveAll(m=>m.chapter==c.id);
                    Data.memories.Add(new Memory {chapter=c.id,route=Data.route});
                }
                Data.chapter = Data.act = "";
            }
            Commit();
        }

        public void Remember(Outfit outfit)
        {
            if(!outfit.Valid)return;
            Data.outfit=outfit;
            Data.hasOutfit=true;
            Commit();
        }

        public void Place(string gift, int slot)
        {
            if (!Data.awards.Contains(gift) || slot < 0 || slot > 2) return;
            var old = Data.decor.Find(d => d.gift == gift);
            var occupied = Data.decor.Find(d => d.slot == slot);
            if (occupied != null && old != null) occupied.slot = old.slot;
            else if (occupied != null) Data.decor.Remove(occupied);
            if (old == null) Data.decor.Add(new Decoration {gift = gift, slot = slot});
            else old.slot = slot;
            Commit();
        }
    }
}
