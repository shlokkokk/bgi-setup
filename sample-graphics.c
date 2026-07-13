#include <graphics.h>
#include <conio.h>

int main() {
    int gd = DETECT, gm;
    char driver[] = "";
    initgraph(&gd, &gm, driver);

    setbkcolor(BLACK);
    cleardevice();

    setcolor(WHITE);
    settextstyle(DEFAULT_FONT, HORIZ_DIR, 2);
    outtextxy(120, 30, (char *)"Sample graphics.h animation");

    setfillstyle(SOLID_FILL, DARKGRAY);
    bar(60, 360, 580, 390);

    setcolor(LIGHTGREEN);
    line(90, 345, 550, 345);

    int x = 100;
    int dx = 6;

    while (!kbhit()) {
        cleardevice();

        setcolor(WHITE);
        outtextxy(120, 30, (char *)"Sample graphics.h animation");

        setfillstyle(SOLID_FILL, DARKGRAY);
        bar(60, 360, 580, 390);

        setcolor(LIGHTGREEN);
        line(90, 345, 550, 345);

        setcolor(YELLOW);
        setfillstyle(SOLID_FILL, YELLOW);
        circle(x, 260, 35);
        floodfill(x, 260, YELLOW);

        setcolor(LIGHTRED);
        settextstyle(DEFAULT_FONT, HORIZ_DIR, 1);
        outtextxy(150, 410, (char *)"Press any key to stop the animation.");

        x += dx;
        if (x >= 540 || x <= 100) {
            dx = -dx;
        }

        delay(20);
    }

    getch();
    closegraph();
    return 0;
}