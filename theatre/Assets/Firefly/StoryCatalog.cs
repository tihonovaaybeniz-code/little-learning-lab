using System;
using System.IO;
using System.Collections.Generic;
using UnityEngine;

namespace Firefly
{
    // 一季的页尾不混入下一季的章节，低龄玩家每页最多在三张卡片间做选择。
    public sealed class StoryCatalog
    {
        public const int PageSize=3;
        public readonly struct Page
        {
            public readonly int first,count,season,offset;
            public Page(int start,int size,int number,int local)
            {
                first=start;count=size;season=number;offset=local;
            }
        }
        public readonly Book firstSeason;
        public readonly Chapter[] chapters;
        public readonly Page[] pages;
        readonly Dictionary<string,int> index=new Dictionary<string,int>();
        readonly Dictionary<string,int> friends=new Dictionary<string,int>();
        public static StoryCatalog Load()
        {
            TextAsset[] sources=Resources.LoadAll<TextAsset>("Story");
            var books=new List<Book>();
            foreach(var source in sources)
            {
                if(!source.name.StartsWith("season",StringComparison.Ordinal))continue;
                var volume=JsonUtility.FromJson<Book>(source.text);
                if(volume==null || source.name!=$"season{volume.season:D2}")
                    throw new InvalidDataException("文件名与季号不一致 "+source.name);
                books.Add(volume);
            }
            var catalog=new StoryCatalog(books.ToArray());
            return catalog;
        }

        public StoryCatalog(params Book[] books)
        {
            var all=new List<Chapter>();
            var sections=new List<Page>();
            Array.Sort(books,(a,b)=>a.season.CompareTo(b.season));
            int last=0;
            foreach(var book in books)
            {
                if(book.season<=last || book.chapters==null || book.chapters.Length==0)
                    throw new InvalidDataException("季号重复或没有章节");
                last=book.season;
                if(book.season==1)firstSeason=book;
                // 第十三个故事为当季结尾。换季时重新分页，避免夏天的章节落在春天的背景上。
                for(int start=0;start<book.chapters.Length;start+=13)
                {
                    int end=Math.Min(start+13,book.chapters.Length);
                    for(int offset=start;offset<end;offset+=PageSize)
                        sections.Add(new Page(all.Count+offset,Math.Min(PageSize,end-offset),last,offset));
                }
                foreach(var c in book.chapters)
                {
                    Validate(c,book.season);
                    if(index.ContainsKey(c.id))throw new InvalidDataException("章节标识重复 "+c.id);
                    index.Add(c.id,all.Count);
                    foreach(string key in c.partners ?? Array.Empty<string>())
                    {
                        if(string.IsNullOrEmpty(key) || friends.ContainsKey(key))
                            throw new InvalidDataException("伙伴重复解锁或未命名 "+key);
                        friends.Add(key,all.Count);
                    }
                    all.Add(c);
                }
            }
            if(all.Count==0)throw new InvalidDataException("缺少分季剧本");
            chapters=all.ToArray();
            pages=sections.ToArray();
            var encore=firstSeason?.encore;
            if(encore==null)return;
            if(encore.bells?.Length!=5 || string.IsNullOrEmpty(encore.title) || string.IsNullOrEmpty(encore.opening) || string.IsNullOrEmpty(encore.closing))
                throw new InvalidDataException("季终故事不完整");
            var used=new HashSet<string>();
            foreach(var key in encore.bells)
            {
                var ch=Array.Find(firstSeason.chapters,c=>c.id==key);
                if(!used.Add(key) || ch==null || string.IsNullOrEmpty(ch.Response(1)?.reprise) || string.IsNullOrEmpty(ch.Response(2)?.reprise))
                    throw new InvalidDataException("季终回声缺少双线记忆 "+key);
            }
        }

        static void Validate(Chapter c,int season)
        {
            if(c==null || string.IsNullOrEmpty(c.id) || c.acts==null || c.acts.Length<2 ||
                c.acts[c.acts.Length-1]?.play!="award" || string.IsNullOrEmpty(c.title))
                throw new InvalidDataException("章节或结尾有误 "+c?.id);
            if(c.props?.Length!=3 || Array.Exists(c.props, key=>!StoryToys.Exists(key)))
                throw new InvalidDataException("章节道具不足 "+c.id);
            if(!StoryToys.IsGiftToken(c.giftMesh))
                throw new InvalidDataException("礼物模型无效 "+c.id);
            var names=new HashSet<string>();
            foreach(var act in c.acts)
            {
                if(act==null || string.IsNullOrEmpty(act.id) || !names.Add(act.id) || string.IsNullOrEmpty(act.play))
                    throw new InvalidDataException("场次重复或未指定玩法 "+c.id);
                if(act.Interlude)new PartnerGame(act);
                if(act.play=="spell")
                {
                    new SpellGame(act,0);
                    if(act.Resolve(2)!=act)new SpellGame(act.Resolve(2),0);
                }
                if(act.play=="award" && act!=c.acts[c.acts.Length-1])
                    throw new InvalidDataException("提前领奖 "+c.id);
                if(act.play!="spell" && act.play!="award" && act.play!="answer" && !act.Interlude &&
                    !StoryBoard.Supports(act.play))throw new InvalidDataException("未知玩法 "+act.play);
                if(act.route<0 || act.route>2 || (act.route!=0 && !StoryBoard.Supports(act.play)))
                    throw new InvalidDataException("无效的回应场次 "+c.id+"/"+act.id);
                if(StoryBoard.Supports(act.play))new StoryBoard(act);
                if(act.play=="answer" || act.play=="award" || StoryBoard.Supports(act.play))
                {
                    if(string.IsNullOrEmpty(act.line) || string.IsNullOrEmpty(act.guide) || string.IsNullOrEmpty(act.caption) ||
                        Array.Exists(act.items??Array.Empty<string>(),key=>!StoryToys.Exists(key)))
                        throw new InvalidDataException("故事、引导或道具有误 "+c.id+"/"+act.id);
                }
                act.season=season;
            }
            int at=Array.FindIndex(c.acts,a=>a.play=="answer");
            if(at<0)
            {
                if(Array.Exists(c.acts,a=>a.route!=0) || c.giftMesh=="chime")
                    throw new InvalidDataException("缺少选择场 "+c.id);
                return;
            }
            var question=c.acts[at];
            if(question.options?.Length!=2 || Array.Exists(question.options,string.IsNullOrEmpty) ||
                question.options[0]==question.options[1] || question.items?.Length!=2 || question.items[0]==question.items[1] ||
                at+3>=c.acts.Length || c.acts[at+1].route!=1 || c.acts[at+2].route!=2 ||
                Array.FindLastIndex(c.acts,a=>a.play=="answer")!=at || Array.FindAll(c.acts,a=>a.route!=0).Length!=2)
                throw new InvalidDataException("回应须有两条独立路线并回到公共场 "+c.id);
        }
        public int Stars(Progress data)
        {
            if(firstSeason==null)return 0;
            int total=0;
            foreach(var c in firstSeason.chapters)if(data.awards.Contains(c.id))total++;
            return total;
        }
        public bool EncoreReady(Progress data)=>firstSeason?.encore!=null && Stars(data)==firstSeason.chapters.Length;
        public int Locate(string id)=>id!=null && index.TryGetValue(id,out int n)?n:-1;
        public int Unlock(string key)=>friends.TryGetValue(key,out int n)?n:-1;
        public bool PartnerUnlocked(string key,Progress data)
        {
            int original=Unlock(key);
            return original>=0 && data.awards.Contains(chapters[original].id);
        }
        public int PageOf(int chapter)
        {
            for(int i=0;i<pages.Length;i++)
                if(chapter>=pages[i].first && chapter<pages[i].first+pages[i].count)return i;
            return 0;
        }
    }
}
