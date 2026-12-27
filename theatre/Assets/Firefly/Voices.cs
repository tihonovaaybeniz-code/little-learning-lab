using System.Collections.Generic;
using UnityEngine;

namespace Firefly
{
    // 切换场次立即取消旧句，整句结束才取下一句。只保留最近的少量音频。
    sealed class Voices
    {
        readonly AudioSource narrator, effects;
        readonly Queue<string> lines = new Queue<string>();
        readonly Queue<AudioClip> cache = new Queue<AudioClip>();
        readonly Progress prefs;
        bool waiting;
        public bool Speaking => narrator.isPlaying;
        public float Remaining => narrator.clip==null?0f:Mathf.Max(0f,narrator.clip.length-narrator.time);

        public Voices(GameObject host, Progress progress)
        {
            prefs=progress;
            narrator=host.AddComponent<AudioSource>();
            effects=host.AddComponent<AudioSource>();
            narrator.playOnAwake=effects.playOnAwake=false;
            narrator.volume=.91f;
            effects.volume=.60f;
        }

        public void Stop()
        {
            lines.Clear();
            narrator.Stop();
            narrator.clip=null;
            effects.Stop();
            waiting=false;
        }

        public void Cue(params string[] keys)
        {
            lines.Clear();
            narrator.Stop();
            narrator.clip=null;
            if(!prefs.voices)return;
            foreach(var key in keys)
                if(!string.IsNullOrEmpty(key))lines.Enqueue(key);
            Tick();
        }

        public void Tick()
        {
            if(waiting || !prefs.voices || narrator.isPlaying || lines.Count==0)return;
            string key=lines.Dequeue();
            AudioClip clip=Resources.Load<AudioClip>("Voices/"+key);
            if(clip==null)return;
            if(!cache.Contains(clip))cache.Enqueue(clip);
            if(cache.Count>14)Resources.UnloadAsset(cache.Dequeue());
            narrator.clip=clip;
            narrator.Play();
        }

        public void Effect(string name)
        {
            if(!prefs.effects)return;
            var clip=Resources.Load<AudioClip>("Effects/"+name);
            if(clip!=null)effects.PlayOneShot(clip);
        }

        public void Freeze(bool value)
        {
            waiting=value;
            if(value){narrator.Pause();effects.Stop();}
            else narrator.UnPause();
        }
    }
}
