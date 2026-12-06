using System;
using System.Collections.Generic;
using UnityEngine;
using UnityEngine.Rendering;

// Self-contained Unity 2D farm. No scene objects or imported sprites required.
public sealed class FarmGame : MonoBehaviour {
    sealed class Plot {
        public int u, v, age = -1;
        public bool wet;
        public Transform root;
    }
    readonly List<Plot> plots = new List<Plot>();
    readonly Dictionary<string, Sprite> sprites = new Dictionary<string, Sprite>();
    readonly List<Transform> chickens = new List<Transform>();
    Camera cam;
    Transform farmer, body, leftFoot, rightFoot;
    Vector2 pos = new Vector2(4.5f, 6.8f), target;
    Vector2 stick;
    int stickFinger = -1, day = 1, gold = 20, seeds = 12, mode;
    int mouseFinger = -2;
    Plot pending;
    int pendingMode;
    bool walking;
    float clock;
    string message = "Use the joystick or tap the farm.";
    readonly string[] modes = { "Sow", "Water", "Harvest" };
    static Color C(string hex) { ColorUtility.TryParseHtmlString("#" + hex, out Color c); return c; }
    static Vector2 P(float u, float v) { return new Vector2((u-v)*.65f, -(u+v)*.4f); }
    static Vector2 Grid(Vector2 p) { return new Vector2(p.x/1.3f-p.y/.8f, -p.x/1.3f-p.y/.8f); }
    static int Depth(float u, float v) { return 100 + Mathf.RoundToInt((u+v)*100); }

    [RuntimeInitializeOnLoadMethod(RuntimeInitializeLoadType.AfterSceneLoad)]
    static void Boot() {
        if (FindFirstObjectByType<FarmGame>() == null)
            new GameObject("Farming Game").AddComponent<FarmGame>();
    }
    void Start() {
        Application.targetFrameRate = 60;
        target = pos;
        cam = Camera.main;
        if (!cam) { var go = new GameObject("Farm Camera"); go.tag = "MainCamera"; cam = go.AddComponent<Camera>(); }
        cam.orthographic = true;
        cam.clearFlags = CameraClearFlags.SolidColor;
        cam.backgroundColor = C("77996b");
        cam.transform.rotation = Quaternion.identity;
        cam.transform.position = new Vector3(P(pos.x,pos.y).x,P(pos.x,pos.y).y,-10);
        BuildFarm();
        MoveCamera(true);
    }
    Sprite Shape(string kind) {
        if (sprites.TryGetValue(kind, out Sprite existing)) return existing;
        const int n = 96;
        var tex = new Texture2D(n,n,TextureFormat.RGBA32,false);
        var px = new Color32[n*n];
        for (int y=0;y<n;y++) for (int x=0;x<n;x++) {
            float a = (x+.5f)/n*2-1, b=(y+.5f)/n*2-1;
            float distance = kind=="diamond" ? Mathf.Abs(a)+Mathf.Abs(b) : kind=="ellipse" ? Mathf.Sqrt(a*a+b*b) : Mathf.Max(Mathf.Abs(a),Mathf.Abs(b));
            float alpha = Mathf.Clamp01((1-distance)*n*.5f);
            float shade = kind=="diamond" ? 1 : Mathf.Clamp01(.82f+.15f*b-.06f*a);
            byte v=(byte)(shade*255);
            px[y*n+x] = new Color32(v,v,v,(byte)(alpha*255));
        }
        tex.SetPixels32(px);tex.Apply();tex.filterMode=FilterMode.Bilinear;
        var sprite=Sprite.Create(tex,new Rect(0,0,n,n),new Vector2(.5f,.5f),n);
        sprites[kind]=sprite;return sprite;
    }
    Transform Group(string name, Vector2 position, int order) {
        var go = new GameObject(name); go.transform.SetParent(transform,false);
        go.transform.position=position;go.AddComponent<SortingGroup>().sortingOrder=order;return go.transform;
    }
    Transform Part(Transform root,string name,string kind,float x,float y,float w,float h,string color,int order,float angle=0) {
        var go=new GameObject(name);go.transform.SetParent(root,false);
        go.transform.localPosition=new Vector3(x,y,0);
        go.transform.localScale=new Vector3(w,h,1);
        go.transform.localRotation=Quaternion.Euler(0,0,angle);
        var sr=go.AddComponent<SpriteRenderer>();sr.sprite=Shape(kind);sr.color=C(color);sr.sortingOrder=order;
        return go.transform;
    }
    Transform Ell(Transform t,float x,float y,float w,float h,string c,int z) { return Part(t,"Oval","ellipse",x,y,w,h,c,z); }
    Transform Box(Transform t,float x,float y,float w,float h,string c,int z,float angle=0) {return Part(t,"Detail","box",x,y,w,h,c,z,angle);}
    void BuildFarm() {
        var ground=Group("Terrain",Vector2.zero,-100);
        string[] greens={"93b760","9abd65","9ab963","a1bf69"};
        for(int u=0;u<11;u++)for(int v=0;v<11;v++) {
            Vector2 p=P(u+.5f,v+.5f);
            Part(ground,"Ground","diamond",p.x,p.y,1.31f,.81f,(v==6||u==4&&v<4)?"c6ad7d":greens[(u*13+v*7)%4],0);
        }
        var random=new System.Random(123);
        for(int i=0;i<420;i++){
            Vector2 p=P((float)random.NextDouble()*11,(float)random.NextDouble()*11);
            Ell(ground,p.x,p.y,.035f,.055f,i%7==0?"f5e5a0":"789e52",1);
        }
        for(int u=5;u<9;u++)for(int v=3;v<6;v++){
            var plot=new Plot{u=u,v=v,root=Group("Plot "+u+","+v,P(u+.5f,v+.5f),0)};
            plots.Add(plot);DrawPlot(plot);
        }
        var pond=Group("Pond",P(2.2f,7.3f),1);
        Ell(pond,0,0,2.7f,1.22f,"b9bd91",0);Ell(pond,0,0,2.49f,1.05f,"5caca9",1);
        for(int i=0;i<6;i++) {float a=i*2.39f;Ell(pond,Mathf.Cos(a)*1.17f,Mathf.Sin(a)*.47f,.27f,.15f,"d2c4a4",2);}
        Ell(pond,-.4f,.12f,.29f,.13f,"7bb65a",3);Ell(pond,-.4f,.17f,.12f,.10f,"f4adcf",4);
        Vector2[] trees={new Vector2(.3f,1.1f),new Vector2(1.2f,.4f),new Vector2(3.5f,.4f),new Vector2(8.7f,.3f),new Vector2(10.4f,1.8f),new Vector2(10.5f,4.7f),new Vector2(10,8.5f),new Vector2(7.8f,10.2f),new Vector2(1,9.5f),new Vector2(.4f,6.6f)};
        for(int i=0;i<trees.Length;i++){
            Vector2 p=trees[i];var t=Group("Orchard tree",P(p.x,p.y),Depth(p.x,p.y));
            Ell(t,.08f,-.05f,1.3f,.42f,"637f49",0);
            Box(t,0,.42f,.17f,.98f,"815337",1);
            Ell(t,-.28f,1.02f,.99f,1.01f,"719c4c",2);Ell(t,.28f,1.07f,.99f,1.04f,"5c8c42",2);
            Ell(t,0,1.36f,1.1f,1.02f,"96bb59",3);Ell(t,-.17f,1.55f,.52f,.34f,"b0cd72",4);
            if(i%2==0)for(int j=0;j<6;j++){float a=j*2.4f;Ell(t,Mathf.Cos(a)*.47f,1.13f+Mathf.Sin(a)*.38f,.135f,.14f,"c65739",5);}
        }
        var house=Group("Hill house",P(2.4f,2.4f),Depth(2.4f,2.4f));
        Ell(house,0,-.05f,3.8f,1.15f,"65804a",0);
        Ell(house,0,.6f,3.9f,2.5f,"638a48",1);Ell(house,-.15f,.7f,3.55f,2.25f,"9db963",2);
        Ell(house,0,.22f,2.96f,1.66f,"947049",3);Ell(house,0,.24f,2.78f,1.5f,"dcb980",4);
        Box(house,.83f,1.68f,.36f,.81f,"998875",5);Box(house,.83f,2.08f,.48f,.13f,"c8b7a0",6);
        Ell(house,-.15f,.14f,1.08f,1.24f,"785337",5);Ell(house,-.15f,.14f,.89f,1.05f,"537b48",6);
        for(int i=-1;i<=1;i++)Box(house,-.15f+i*.21f,.14f,.025f,.86f,"3d6542",7);
        Ell(house,.06f,.13f,.10f,.10f,"e9be68",8);
        foreach(float x in new[]{-1.0f,.88f}){
            Ell(house,x,.34f,.59f,.61f,"795136",5);Ell(house,x,.34f,.47f,.49f,"f3c878",6);
            Box(house,x,.34f,.42f,.048f,"987044",7);Box(house,x,.34f,.048f,.45f,"987044",7);
        }
        for(int i=0;i<10;i++){float x=-1.52f+i*.31f;Ell(house,x,-.36f,.29f,.2f,"527943",9);Ell(house,x,-.28f,.12f,.12f,i%2==0?"f5d477":"e39fa9",10);}
        for(int i=0;i<3;i++)Ell(house,-.15f,-.45f-i*.12f,.75f+i*.10f,.16f,"c6b28b",9);
        var coop=Group("Chicken coop",P(8,7.5f),Depth(8,7.5f));
        Ell(coop,0,0,1.42f,.45f,"65804a",0);
        Box(coop,0,.45f,1.07f,.9f,"c49a62",1);
        for(int i=0;i<5;i++)Box(coop,0,.13f+i*.16f,1.01f,.025f,"9a734a",2);
        Box(coop,-.28f,.97f,.83f,.22f,"9f593a",4,34);Box(coop,.28f,.97f,.83f,.22f,"7f4632",4,-34);
        Ell(coop,0,.28f,.32f,.48f,"513d2b",3);Box(coop,-.14f,-.05f,.32f,.65f,"c3a06d",5,-20);
        for(int i=0;i<4;i++){
            var ch=Group("Hen",P(7+i*.65f,8.5f),Depth(7+i*.65f,8.5f));
            Ell(ch,0,0,.35f,.13f,"657e49",0);Ell(ch,0,.14f,.36f,.27f,i%2==0?"f1e3cc":"b87d49",1);
            Ell(ch,.13f,.27f,.19f,.19f,"efe0c8",2);Ell(ch,.14f,.37f,.09f,.07f,"ba4d39",3);Ell(ch,.21f,.25f,.10f,.06f,"e3ac48",3);
            Ell(ch,.16f,.29f,.035f,.035f,"423021",4);chickens.Add(ch);
        }
        farmer=Group("Chibi farmer",P(pos.x,pos.y),Depth(pos.x,pos.y));
        Ell(farmer,0,-.025f,.62f,.22f,"65774c",0);
        leftFoot=Ell(farmer,-.16f,.10f,.24f,.16f,"e6b487",2);rightFoot=Ell(farmer,.16f,.10f,.24f,.16f,"e6b487",2);
        body=new GameObject("Animated body").transform;body.SetParent(farmer,false);
        Ell(body,0,.37f,.46f,.48f,"eddbb6",3);Box(body,-.14f,.37f,.16f,.4f,"527448",4,-5);Box(body,.14f,.37f,.16f,.4f,"365c3b",4,5);
        Box(body,0,.22f,.43f,.07f,"6a4930",5);Ell(body,0,.22f,.09f,.07f,"e5bf74",6);
        Ell(body,-.27f,.36f,.15f,.25f,"e3b58a",4);Ell(body,.27f,.36f,.15f,.25f,"e3b58a",4);
        Ell(body,-.32f,.84f,.22f,.17f,"edb88a",5);Ell(body,.32f,.84f,.22f,.17f,"edb88a",5);
        Ell(body,0,.86f,.67f,.66f,"80563c",6);Ell(body,0,.84f,.60f,.59f,"eab98b",7);
        for(int i=0;i<9;i++){float x=-.27f+i*.0675f,y=1.08f+.075f*Mathf.Sin(i*Mathf.PI/8);Ell(body,x,y,.19f,.19f,"805336",8);Ell(body,x-.015f,y+.023f,.13f,.12f,"b08357",9);}
        foreach(float x in new[]{-.12f,.12f}){Ell(body,x,.85f,.13f,.17f,"fff5df",9);Ell(body,x+.01f,.84f,.085f,.13f,"463529",10);Ell(body,x-.006f,.875f,.035f,.04f,"ffffff",11);Ell(body,x*1.65f,.73f,.12f,.07f,"e59b86",9);}
        Ell(body,0,.77f,.07f,.065f,"e1a777",10);Ell(body,0,.68f,.10f,.04f,"995e49",10);
    }
    void DrawPlot(Plot p) {
        for(int i=p.root.childCount-1;i>=0;i--){var child=p.root.GetChild(i);child.gameObject.SetActive(false);Destroy(child.gameObject);}
        Part(p.root,"Soil","diamond",0,0,1.18f,.72f,p.wet?"694934":"a87349",0);
        for(int i=0;i<3;i++)Box(p.root,-.26f+i*.26f,.015f,.65f,.035f,"815635",1,-31);
        if(p.age<0)return;
        for(int i=0;i<4;i++){
            float x=(i%2-.5f)*.38f,y=(i/2-.5f)*.21f,h=.10f+p.age*.08f;
            Box(p.root,x,y+h*.5f,.036f,h,"3b773b",2);
            Ell(p.root,x-.06f,y+h,.15f,.07f,"74ae4c",3);Ell(p.root,x+.06f,y+h+.035f,.15f,.07f,"97c85d",3);
            if(p.age==2)Ell(p.root,x,y,.105f,.17f,"ed913e",2);
        }
    }
    void ApplyTool(Plot p,int tool) {
        if(tool==0){if(p.age>=0){message="Already planted.";return;}if(seeds==0){message="No seeds.";return;}p.age=0;seeds--;message="Carrots planted.";}
        else if(tool==1){if(p.age<0||p.age>=2){message="Choose a growing crop.";return;}p.wet=true;message="Watered. Advance the day.";}
        else {if(p.age<2){message="Not ready yet.";return;}p.age=-1;p.wet=false;gold+=8;seeds+=2;message="Harvested! +8 gold, +2 seeds.";}
        DrawPlot(p);
    }
    void UseNearby(){
        Plot best=null;float d=1.45f;
        foreach(var p in plots){float q=Vector2.Distance(pos,new Vector2(p.u+.5f,p.v+.5f));if(q<=d){d=q;best=p;}}
        if(best==null){message="Move closer to a plot.";return;}pending=null;ApplyTool(best,mode);
    }
    void NextDay(){day++;foreach(var p in plots){if(p.wet&&p.age>=0)p.age=Mathf.Min(2,p.age+1);p.wet=false;DrawPlot(p);}message="A new day! Watered crops grew.";}
    float UiScale => Mathf.Clamp(Screen.width/460f,.85f,2f);
    Rect StickRect {get {float s=UiScale;return new Rect(16*s,Screen.height-166*s,108*s,108*s);}}
    Rect UseRect {get {float s=UiScale;return new Rect(Screen.width-86*s,Screen.height-150*s,70*s,70*s);}}
    Vector2 ScreenGui(Vector2 p){return new Vector2(p.x,Screen.height-p.y);}
    void SetStick(Vector2 screen){Vector2 q=(ScreenGui(screen)-StickRect.center)/(StickRect.width*.33f);stick=Vector2.ClampMagnitude(new Vector2(q.x,-q.y),1);}
    bool InUi(Vector2 screen){Vector2 q=ScreenGui(screen);return q.y<55*UiScale||q.y>Screen.height-48*UiScale||StickRect.Contains(q)||UseRect.Contains(q);}
    void TapFarm(Vector2 screen){
        if(InUi(screen)||stickFinger!=-1)return;
        Vector3 p=cam.ScreenToWorldPoint(new Vector3(screen.x,screen.y,10));Vector2 uv=Grid(new Vector2(p.x,p.y));
        if(uv.x<0||uv.y<0||uv.x>=11||uv.y>=11)return;
        target=uv;pending=null;
        foreach(var bed in plots)if(Mathf.FloorToInt(uv.x)==bed.u&&Mathf.FloorToInt(uv.y)==bed.v){target=new Vector2(bed.u+.5f,bed.v+.5f);pending=bed;pendingMode=mode;break;}
    }
    void ReadInput(){
        if(Input.touchCount>0){
            for(int i=0;i<Input.touchCount;i++){
                Touch t=Input.GetTouch(i);
                if(t.phase==TouchPhase.Began){
                    if(stickFinger==-1&&StickRect.Contains(ScreenGui(t.position))){stickFinger=t.fingerId;pending=null;SetStick(t.position);}
                    else TapFarm(t.position);
                }else if(t.fingerId==stickFinger){
                    if(t.phase==TouchPhase.Ended||t.phase==TouchPhase.Canceled){stickFinger=-1;stick=Vector2.zero;}
                    else SetStick(t.position);
                }
            }
        }else {
            if(stickFinger>=0){stickFinger=-1;stick=Vector2.zero;}
            Vector2 m=Input.mousePosition;
            if(Input.GetMouseButtonDown(0)){
                if(StickRect.Contains(ScreenGui(m))){stickFinger=mouseFinger;pending=null;SetStick(m);}else TapFarm(m);
            }
            if(stickFinger==mouseFinger){
                if(!Input.GetMouseButton(0)){stickFinger=-1;stick=Vector2.zero;}else SetStick(m);
            }
        }
        if(!Application.isFocused){stickFinger=-1;stick=Vector2.zero;}
    }
    void Update(){
        if(!cam)return;
        ReadInput();float dt=Mathf.Min(Time.deltaTime,.05f);clock+=dt;
        Vector2 key=new Vector2((Input.GetKey(KeyCode.D)||Input.GetKey(KeyCode.RightArrow)?1:0)-(Input.GetKey(KeyCode.A)||Input.GetKey(KeyCode.LeftArrow)?1:0),(Input.GetKey(KeyCode.W)||Input.GetKey(KeyCode.UpArrow)?1:0)-(Input.GetKey(KeyCode.S)||Input.GetKey(KeyCode.DownArrow)?1:0));
        Vector2 move=Vector2.ClampMagnitude(stick+key,1);walking=move.magnitude>.12f;
        if(walking){
            Vector2 delta=Grid(move);pos+=delta.normalized*4*move.magnitude*dt;
            pos=new Vector2(Mathf.Clamp(pos.x,.15f,10.85f),Mathf.Clamp(pos.y,.15f,10.85f));target=pos;pending=null;
        }else {
            walking=Vector2.Distance(pos,target)>.035f;pos=Vector2.MoveTowards(pos,target,4*dt);
            if(Vector2.Distance(pos,target)<.035f&&pending!=null){ApplyTool(pending,pendingMode);pending=null;}
        }
        farmer.position=P(pos.x,pos.y);farmer.GetComponent<SortingGroup>().sortingOrder=Depth(pos.x,pos.y);
        float step=walking?Mathf.Sin(clock*14)*.07f:0;
        leftFoot.localPosition=new Vector3(-.16f,.10f+step,0);rightFoot.localPosition=new Vector3(.16f,.10f-step,0);
        body.localPosition=new Vector3(0,walking?Mathf.Abs(step)*.45f:Mathf.Sin(clock*2)*.012f,0);
        for(int i=0;i<chickens.Count;i++){float u=7+i*.65f+Mathf.Sin(clock*.8f+i)*.15f,v=8.5f+Mathf.Cos(clock+i)*.15f;chickens[i].position=P(u,v);chickens[i].GetComponent<SortingGroup>().sortingOrder=Depth(u,v);}
        MoveCamera(false);
    }
    void MoveCamera(bool snap){
        cam.orthographicSize=Screen.width<Screen.height?4.7f:5.2f;
        Vector2 p=P(pos.x,pos.y);float hx=cam.orthographicSize*cam.aspect;
        float x=hx>=7.4f?0:Mathf.Clamp(p.x,-7.4f+hx,7.4f-hx);
        float hy=cam.orthographicSize,y=hy>=5.2f?-3.8f:Mathf.Clamp(p.y+.35f,-9+hy,1.4f-hy);
        Vector3 goal=new Vector3(x,y,-10);cam.transform.position=snap?goal:Vector3.Lerp(cam.transform.position,goal,1-Mathf.Exp(-8*Time.deltaTime));
    }
    void OnGUI(){
        if(!cam)return;
        float s=UiScale;
        GUI.skin.label.fontSize=Mathf.RoundToInt(14*s);GUI.skin.button.fontSize=Mathf.RoundToInt(14*s);
        GUI.color=C("233b2e");GUI.Box(new Rect(0,0,Screen.width,52*s),"");GUI.color=Color.white;
        GUI.Label(new Rect(10*s,4*s,Screen.width-20*s,24*s),"Greenhill Farm   |   Day "+day+"   Gold "+gold+"   Seeds "+seeds);
        GUI.Label(new Rect(10*s,26*s,Screen.width-20*s,24*s),message);
        Rect sr=StickRect;GUI.color=new Color(.18f,.28f,.19f,.62f);GUI.DrawTexture(sr,Shape("ellipse").texture);
        float k=44*s;Vector2 center=sr.center+new Vector2(stick.x,-stick.y)*sr.width*.33f;
        GUI.color=C("e8bc66");GUI.DrawTexture(new Rect(center.x-k/2,center.y-k/2,k,k),Shape("ellipse").texture);GUI.color=Color.white;
        if(GUI.Button(UseRect,modes[mode]))UseNearby();
        float bw=Screen.width/4;
        for(int i=0;i<3;i++){GUI.color=i==mode?C("e8bc66"):Color.white;if(GUI.Button(new Rect(i*bw+2,Screen.height-46*s,bw-4,44*s),modes[i]))mode=i;}
        GUI.color=Color.white;if(GUI.Button(new Rect(3*bw+2,Screen.height-46*s,bw-4,44*s),"Next day"))NextDay();
    }
}
