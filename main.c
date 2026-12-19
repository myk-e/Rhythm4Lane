#include <3ds.h>
#include <citro2d.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <math.h>

#define SCREEN_W 400
#define SCREEN_H 240
#define LANE_W 78
#define LANE_X 44
#define HIT_Y 198
#define NOTE_H 12
#define MAX_NOTES 1600
#define AUDIO_RATE 22050

typedef struct { float time; u8 lane; bool judged; } Note;
static Note notes[MAX_NOTES];
static int noteCount = 0;
static u8 *audioData = NULL;
static u32 audioBytes = 0;
static ndspWaveBuf wave;
static u64 audioStartFrame = 0;
static bool audioStarted = false;
static float songTime = 0;
static int score = 0, combo = 0, bestCombo = 0, judgedCount = 0;
static int laneHits[4] = {0};
static C2D_TextBuf textBuf;
static C2D_Font font;

static bool loadFile(const char *path, u8 **data, u32 *size) {
    FILE *f = fopen(path, "rb");
    if (!f) return false;
    fseek(f, 0, SEEK_END); long n = ftell(f); fseek(f, 0, SEEK_SET);
    if (n <= 0) { fclose(f); return false; }
    *data = (u8*)linearAlloc((u32)n);
    if (!*data) { fclose(f); return false; }
    *size = (u32)n;
    bool ok = fread(*data, 1, (size_t)n, f) == (size_t)n;
    fclose(f); return ok;
}

/* Prototype chart: evenly spaced beats with varied four-lane patterns.
   Replace with an authored chart after checking the song's BPM and offsets. */
static void makeChart(void) {
    float beat = 0.50f;
    for (int i=0; i<480 && noteCount<MAX_NOTES; ++i) {
        if ((i%4)!=3 || (i%12)==7) {
            Note *n=&notes[noteCount++];
            n->time = 2.0f + i*beat;
            n->lane = (u8)((i*7 + i/3) % 4);
            n->judged = false;
        }
    }
}
static void startAudio(void) {
    if (!audioData || audioBytes < 44) return;
    /* WAV header: this project ships PCM16 mono 22050 Hz. */
    u32 dataSize = audioBytes - 44;
    memset(&wave, 0, sizeof(wave));
    wave.data_vaddr = audioData + 44;
    wave.nsamples = dataSize / 2;
    DSP_FlushDataCache(wave.data_vaddr, dataSize);
    ndspChnReset(0);
    ndspChnSetInterp(0, NDSP_INTERP_LINEAR);
    ndspChnSetRate(0, AUDIO_RATE);
    ndspChnSetFormat(0, NDSP_FORMAT_MONO_PCM16);
    ndspChnSetMix(0, 1,1,1,1);
    ndspChnWaveBufAdd(0, &wave);
    audioStartFrame = ndspGetFrameCount();
    audioStarted = true;
}
static void drawText(float x,float y,const char *s,float scale,u32 color) {
    C2D_Text t; C2D_TextParse(&t,textBuf,font,s); C2D_TextOptimize(&t);
    C2D_DrawText(&t,C2D_AlignLeft,x,y,0,scale,scale,color);
}
static void drawGame(void) {
    C2D_TargetClear(NULL, C2D_Color32(10,13,27,255));
    C2D_SceneBegin(C2D_CreateScreenTarget(GFX_TOP,GFX_LEFT));
    C2D_DrawRectSolid(0,0,0,400,240,C2D_Color32(9,12,25,255));
    drawText(12,8,"4 LANE RHYTHM",0.55f,C2D_Color32(255,255,255,255));
    char info[80]; snprintf(info,sizeof(info),"SCORE %07d   COMBO %d",score,combo);
    drawText(12,31,info,0.42f,C2D_Color32(100,230,255,255));
    for(int l=0;l<4;l++) {
        float x=LANE_X+l*LANE_W;
        C2D_DrawRectSolid(x,55,0,LANE_W-3,160,C2D_Color32(25+l*4,32+l*3,54+l*5,255));
        C2D_DrawRectSolid(x,HIT_Y,0,LANE_W-3,3,C2D_Color32(255,220,90,255));
        char k[2]={(char)('A'+l),0};
        drawText(x+30,216,k,0.45f,C2D_Color32(220,230,255,255));
    }
    if(audioStarted) {
        for(int i=0;i<noteCount;i++) if(!notes[i].judged) {
            float dt=notes[i].time-songTime;
            float y=HIT_Y-dt*250.0f;
            if(y>-NOTE_H && y<240) {
                float x=LANE_X+notes[i].lane*LANE_W+8;
                C2D_DrawRectSolid(x,y,0,LANE_W-19,NOTE_H,C2D_Color32(70,220,255,255));
            }
        }
    }
    C2D_SceneBegin(C2D_CreateScreenTarget(GFX_BOTTOM,GFX_LEFT));
    C2D_TargetClear(NULL,C2D_Color32(12,16,31,255));
    drawText(12,8,"TOUCH / BUTTON GUIDE",0.5f,C2D_Color32(255,255,255,255));
    const u32 colors[4]={0xFF50D8FF,0xFF66E89B,0xFFFFC45B,0xFFFF719B};
    const char *keys[4]={"A","B","X","Y"};
    for(int l=0;l<4;l++) {
        float x=18+l*96;
        C2D_DrawRectSolid(x,58,0,82,105,colors[l]);
        drawText(x+32,92,keys[l],0.9f,C2D_Color32(10,15,25,255));
    }
    drawText(16,185,"Tap a panel or press its button",0.42f,C2D_Color32(220,230,255,255));
    drawText(16,207,"START: begin   SELECT: quit",0.38f,C2D_Color32(150,170,205,255));
}
static void hitLane(int lane) {
    float best=999.0f; int bi=-1;
    for(int i=0;i<noteCount;i++) if(!notes[i].judged && notes[i].lane==lane) {
        float d=fabsf(notes[i].time-songTime);
        if(d<best){best=d;bi=i;}
    }
    if(bi>=0 && best<=0.18f) {
        notes[bi].judged=true; judgedCount++;
        int add=best<=0.07f?1000:best<=0.13f?700:400;
        score+=add; combo++; if(combo>bestCombo)bestCombo=combo; laneHits[lane]++;
    } else { combo=0; }
}
int main(void) {
    gfxInitDefault(); romfsInit(); ndspInit();
    C3D_Init(C3D_DEFAULT_CMDBUF_SIZE);
    C2D_Init(C2D_DEFAULT_MAX_OBJECTS); C2D_Prepare();
    textBuf=C2D_TextBufNew(4096); font=C2D_FontLoadSystem(CFG_REGION_USA);
    makeChart();
    loadFile("romfs:/music.wav",&audioData,&audioBytes);
    bool running=true, started=false;
    while(aptMainLoop() && running) {
        hidScanInput();
        u32 down=hidKeysDown();
        if(down&KEY_SELECT) running=false;
        if(!started && (down&KEY_START)) { startAudio(); started=true; }
        if(started && audioStarted) {
            songTime=(float)(ndspGetFrameCount()-audioStartFrame)/(float)AUDIO_RATE;
            if(down&KEY_A)hitLane(0); if(down&KEY_B)hitLane(1);
            if(down&KEY_X)hitLane(2); if(down&KEY_Y)hitLane(3);
            touchPosition tp; hidTouchRead(&tp);
            if(down&KEY_TOUCH) {
                int lane=tp.px/96;
                if(lane>=0&&lane<4)hitLane(lane);
            }
            for(int i=0;i<noteCount;i++) if(!notes[i].judged && notes[i].time<songTime-0.20f) {
                notes[i].judged=true; judgedCount++; combo=0;
            }
        }
        drawGame();
        gfxFlushBuffers(); gfxSwapBuffers(); gspWaitForVBlank();
    }
    ndspChnReset(0); ndspExit();
    if(audioData)linearFree(audioData);
    C2D_TextBufDelete(textBuf); C2D_FontFree(font);
    C2D_Fini(); C3D_Fini(); romfsExit(); gfxExit();
    return 0;
}
