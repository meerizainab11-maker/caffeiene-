
// DEAR DATA 100: A TERM OF CAFFEINE


ArrayList<Drink> drinks = new ArrayList<Drink>();   // one Drink object per observation
String[] DAYS = {"Mon", "Tue", "Wed", "Thu", "Fri", "Sat", "Sun"};
int weeks = 1;
boolean missingFile = false;

// layout numbers
float marginLeft = 120, marginTop = 140, marginRight = 40, marginBottom = 100;
float cellW, cellH, maxSize;

// colours
color BG     = color(250, 244, 232);
color INK    = color(60, 45, 40);
color COFFEE = color(120, 80, 50);
color REDBULL = color(230, 60, 70);
color MATCHA = color(110, 170, 80);
color OTHER  = color(170);


// ============================================================
// THE CLASS: one Drink = one data point (one row of the sheet)
// ============================================================
class Drink {
  // --- properties ---
  int day;          // 0 = Mon ... 6 = Sun
  int week;         // 0 = first week
  float hour;       // 9.25 means 9:15. -1 if I forgot to write it down
  String type;      // coffee, redbull, matcha, none ...
  String place;     // home, shop, cafe
  float mg;         // caffeine in mg
  float x, y, size; // where and how big it is on screen

  // --- constructor: runs when we write new Drink(...) ---
  Drink(int day, int week, float hour, String type, String place, float mg) {
    this.day = day;
    this.week = week;
    this.hour = hour;
    this.type = type;
    this.place = place;
    this.mg = mg;
  }

  // --- turn the data into a position and a size ---
  void layout() {
    float centreX = marginLeft + day * cellW + cellW / 2;
    float centreY = marginTop + week * cellH + cellH / 2;
    float shift = 0;
    if (hour >= 0) shift = map(constrain(hour, 6, 18), 6, 18, -cellW * 0.3, cellW * 0.3);
    x = centreX + shift;
    y = centreY;
    if (type.equals("none")) size = 12;
    else size = map(mg, 0, 100, 8, maxSize);
  }

  // --- draw this drink ---
  void display() {
    if (type.equals("none")) {            // no caffeine: empty ring
      noFill();
      stroke(INK, 140);
      strokeWeight(1.5);
      ellipse(x, y, size, size);
      return;
    }
    noStroke();
    fill(drinkColour(), 210);
    rectMode(CENTER);
    if (place.equals("shop")) {
      rect(x, y, size * 0.9, size * 0.9, 4);
    } else if (place.equals("cafe")) {
      triangle(x, y - size * 0.6, x - size * 0.58, y + size * 0.45, x + size * 0.58, y + size * 0.45);
    } else {
      ellipse(x, y, size, size);          // home
    }
  }

  color drinkColour() {
    if (type.equals("coffee"))  return COFFEE;
    if (type.equals("redbull")) return REDBULL;
    if (type.equals("matcha"))  return MATCHA;
    return OTHER;
  }

  // --- helpers for the hover box ---
  boolean isNear(float mx, float my) {
    return dist(mx, my, x, y) < max(size / 2, 14);
  }

  String describe() {
    String s = DAYS[day] + ", week " + (week + 1) + ": ";
    if (type.equals("none")) return s + "no caffeine";
    s += (type.equals("") ? "unrecorded" : type) + ", " + int(mg) + " mg";
    if (hour >= 0) s += ", " + int(hour) + ":" + nf(round((hour % 1) * 60), 2);
    return s + ", " + place;
  }
}


// ============================================================
// SETUP: load the data and build the Drink objects
// ============================================================
void setup() {
  size(1000, 800);
  textFont(createFont("SansSerif", 14));
  loadData();
  for (Drink d : drinks) d.layout();
}

// get one cell of a row as clean lowercase text ("" if empty)
String cleanText(TableRow row, int col) {
  if (col >= row.getColumnCount()) return "";
  String s = row.getString(col);
  if (s == null) return "";
  return s.trim().toLowerCase();
}

int dayNumber(String text) {                 // "thur" -> 3
  if (text.length() < 3) return -1;
  String firstThree = text.substring(0, 3);
  for (int i = 0; i < 7; i++) {
    if (DAYS[i].toLowerCase().equals(firstThree)) return i;
  }
  return -1;
}

float hourNumber(String text) {              // "9:15" -> 9.25
  String[] parts = split(text, ':');
  if (parts.length != 2) return -1;
  return float(parts[0]) + float(parts[1]) / 60.0;
}

void loadData() {
  Table table = loadTable("caffeine.csv", "header");
  if (table == null) {
    missingFile = true;
    return;
  }

  int lastDay = -1;
  int week = 0;

  for (TableRow row : table.rows()) {
    int day = dayNumber(cleanText(row, 0));
    if (day < 0) continue;                       // skip blank/odd rows
    if (day <= lastDay) week++;                  // day number went back -> new week
    lastDay = day;

    String time  = cleanText(row, 1);
    String type  = cleanText(row, 2);
    String place = cleanText(row, 4);
    String mgText = cleanText(row, 3);

    // clean up the messy bits
    if (time.equals("none") || type.equals("none")) type = "none";
    if (type.startsWith("re") && type.endsWith("bull")) type = "redbull";   // "rebull"
    if (place.contains("cafe")) place = "cafe";                              // "city cafe"

    float mg = 0;
    if (mgText.length() > 0) mg = float(mgText);
    else if (type.equals("redbull")) mg = 80;    // missing mg: use usual amount
    else if (type.equals("coffee"))  mg = 96;
    else if (type.equals("matcha"))  mg = 48;

    drinks.add(new Drink(day, week, hourNumber(time), type, place, mg));
  }

  weeks = week + 1;
  cellW = (width - marginLeft - marginRight) / 7.0;
  cellH = (height - marginTop - marginBottom) / weeks;
  maxSize = min(cellW * 0.55, cellH * 0.8);
}


// ============================================================
// DRAW
// ============================================================
void draw() {
  background(BG);

  if (missingFile) {
    fill(INK);
    textAlign(LEFT, TOP);
    textSize(18);
    text("Could not find caffeine.csv\nPut it in a folder called 'data' inside your sketch folder,\nthen press Run again.", 40, 40);
    return;
  }

  drawGrid();

  Drink hovered = null;
  for (Drink d : drinks) {
    d.display();
    if (d.isNear(mouseX, mouseY)) hovered = d;
  }

  drawTitle();
  drawLegend();
  if (hovered != null) drawTooltip(hovered);
}

void drawGrid() {
  rectMode(CORNER);
  stroke(INK, 40);
  strokeWeight(1);
  fill(INK, 12);
  for (int w = 0; w < weeks; w++) {
    for (int d = 0; d < 7; d++) {
      rect(marginLeft + d * cellW + 3, marginTop + w * cellH + 3, cellW - 6, cellH - 6, 8);
    }
  }
  noStroke();
  fill(INK);
  textSize(14);
  textAlign(CENTER, BOTTOM);
  for (int d = 0; d < 7; d++) text(DAYS[d], marginLeft + d * cellW + cellW / 2, marginTop - 8);
  textAlign(RIGHT, CENTER);
  for (int w = 0; w < weeks; w++) text("Week " + (w + 1), marginLeft - 14, marginTop + w * cellH + cellH / 2);
}

void drawTitle() {
  fill(INK);
  textAlign(LEFT, TOP);
  textSize(28);
  text("A Term of Caffeine", marginLeft, 40);
  textSize(14);
  text(drinks.size() + " observations  |  one cell = one day, one row = one week", marginLeft, 82);
}

void drawLegend() {
  float y = height - 62;
  float x = marginLeft;
  textAlign(LEFT, CENTER);
  textSize(13);
  noStroke();

  String[] names = {"coffee", "red bull", "matcha"};
  color[] cols = {COFFEE, REDBULL, MATCHA};
  for (int i = 0; i < 3; i++) {
    fill(cols[i]);
    ellipse(x, y, 14, 14);
    fill(INK);
    text(names[i], x + 14, y);
    x += 100;
  }

  x += 20;
  fill(INK, 200);
  ellipse(x, y, 14, 14);
  text("home", x + 12, y);
  x += 80;
  rectMode(CENTER);
  rect(x, y, 13, 13, 2);
  text("shop", x + 12, y);
  x += 80;
  triangle(x, y - 8, x - 7.5, y + 6, x + 7.5, y + 6);
  text("cafe", x + 12, y);

  fill(INK);
  textSize(12);
  text("bigger = more mg of caffeine  |  left to right in a cell = earlier to later in the day  |  empty ring = none", marginLeft, height - 30);
}

void drawTooltip(Drink d) {
  String message = d.describe();
  textSize(14);
  float w = textWidth(message) + 20;
  float tx = constrain(d.x - w / 2, 10, width - w - 10);
  float ty = d.y - d.size / 2 - 38;
  rectMode(CORNER);
  noStroke();
  fill(INK);
  rect(tx, ty, w, 26, 6);
  fill(255);
  textAlign(LEFT, CENTER);
  text(message, tx + 10, ty + 13);
}

void keyPressed() {
  if (key == 's') saveFrame("caffeine-####.png");
}
