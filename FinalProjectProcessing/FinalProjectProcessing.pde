/*
    Processing Component - Alex Imbert - Space Invaders Game
    
    This script implements game logic for a Space Invaders game using image assets, 
    player movement from Arduino input, alien movement and projectile interactions.
    
    Requires:
      - Image assets in the correct directory
      - An arduino setup similar to the attached fritzing layout
      
    General Gameplay:
    - The potentiometer controls player movement in the X-axis.
    - Aliens will automatically move and fire at the player.
    - The player can fire bullets at the aliens to destroy them to gain score and tell the arduino to play a sound on the buzzer.
    - Shoot the bonus ship for a bonus 100 points.
    - If the player is hit the buzzer will play a noise and an LED will light up, indicating you lost a life.
    - If 3 lives are lost the LEDS flash 3 times and the game restarts with a sad tune playing from the buzzer.
    - When the player destroys all the aliens a new round will start, and the rounds will get harder and harder.
*/



import processing.serial.*;

class AssetManager {
  PImage playerImg;
  PImage alienImg;
  PImage laserImg;
  PImage bulletImg;
  PImage bonusShipImg;

  AssetManager() {
    playerImg = loadImage("Player.png");
    alienImg = loadImage("Alien.png");
    laserImg = loadImage("Laser.png");
    bulletImg = loadImage("Laser2.png");
    bonusShipImg = loadImage("BonusShip.png");
  }
}

class Bullet {
  float x;
  float y;
  static final int BULLET_RECT_HEIGHT = 40;
  static final int BULLET_RECT_WIDTH = 20;
  float speed = 18f;

  Bullet(float startX, float startY) {
    x = startX;
    y = startY;
  }

  void display(AssetManager asset) {
    image(asset.bulletImg, x, y, BULLET_RECT_WIDTH, BULLET_RECT_HEIGHT);
  }

  void translateY() {
    y -= speed;
  }
};

class Player {
  static final int PLAYER_START_X = 100;
  static final int PLAYER_START_Y = 850;
  static final int PLAYER_SIZE = 75;
  static final int PLAYER_START_LIVES = 3;

  int x;
  int y;
  int xDirection;
  int lives;

  Player() {
    x = PLAYER_START_X;
    y = PLAYER_START_Y;
    lives = PLAYER_START_LIVES;
  }

  void display(AssetManager asset) {
    image(asset.playerImg, x, y, PLAYER_SIZE, PLAYER_SIZE);
  }

  void updateXPos(int newXPosition) {
    x = newXPosition;
  }
  boolean playerHit(Laser currLaser) {
    boolean checkVertically = currLaser.y <= this.y + this.PLAYER_SIZE && currLaser.y + currLaser.LASER_RECT_HEIGHT >= this.y;
    boolean checkHorizontally = currLaser.x + currLaser.LASER_RECT_WIDTH > this.x && currLaser.x < this.x + this.PLAYER_SIZE;
    if (checkVertically && checkHorizontally) {
      return true;
    }
    return false;
  }
};

class Alien {
  float x;
  float y;
  static final float ALIEN_SIZE = 60;
  static final float ALIEN_START_SPEED = 2;
  boolean alive = true;
  float speed = 2;
  
  float dropDistance = 9;

  Alien(float startX, float startY) {
    x = startX;
    y = startY;
    speed = ALIEN_START_SPEED;
  }
  void display(AssetManager asset) {
    if (alive) {
      image(asset.alienImg, x, y, ALIEN_SIZE, ALIEN_SIZE);
    }
  }
  void translateX() {
    x += speed;
  }
  boolean alienEdgeDetection() {
    if ((this.x + this.ALIEN_SIZE) >= width || (this.x) <= 0) {
        return true;
    }
    return false;
  }
  boolean touchesPlayer(Player p) {
    boolean checkVertically = this.y + this.ALIEN_SIZE >= p.y && this.y <= p.y + p.PLAYER_SIZE;
    boolean checkHorizontally = this.x + this.ALIEN_SIZE >= p.x && this.x <= p.x + p.PLAYER_SIZE;
    if (checkVertically && checkHorizontally) return true;
    return false;
  }
  boolean isHit(Bullet bullet){
    boolean checkVertically = bullet.y <= this.y + this.ALIEN_SIZE && bullet.y + bullet.BULLET_RECT_HEIGHT >= this.y;
    boolean checkHorizontally = bullet.x + bullet.BULLET_RECT_HEIGHT > this.x && bullet.x < this.x + this.ALIEN_SIZE;
    if(checkVertically && checkHorizontally) return true;
    return false;
  }
  void dropAndFlipSpeed(){
    y += dropDistance;
    speed *= -1; 
  }
  void increaseSpeed(float amount){
    if(speed < 0) speed *= -1;
    speed += amount;
  }
}
class Laser {
  float x;
  float y;
  
  static final int LASER_RECT_WIDTH = 10;
  static final int LASER_RECT_HEIGHT = 40;
  static final int LASER_SPEED = 7;


  Laser(float startX, float startY) {
    x = startX;
    y = startY;
  }

  void translateY() {
    y += LASER_SPEED;
  }
  void display(AssetManager asset) {
    image(asset.laserImg, x, y, LASER_RECT_WIDTH, LASER_RECT_HEIGHT);
  }

};
class BonusShip {
  float x;
  float y;
  static final int SHIP_RECT_WIDTH = 79;
  static final int SHIP_RECT_HEIGHT = 59;
  static final float SHIP_START_SPEED = 5.6f;
  static final float SHIP_START_X = 50f;
  static final float SHIP_START_Y = 50f;

  float speed;

  BonusShip() {
    x = SHIP_START_X;
    y = SHIP_START_Y;
    speed = SHIP_START_SPEED;

  }
  
  void translateX() {
    x += speed;
  }
  void display(AssetManager asset) {
    image(asset.bonusShipImg, x, y, SHIP_RECT_WIDTH, SHIP_RECT_HEIGHT);
  }
  
  boolean shipBulletDetection(ArrayList<Bullet> bullets) {
    for (int i = 0; i < bullets.size(); i++) {
      Bullet currBullet = bullets.get(i);
      boolean checkVertically = currBullet.y <= this.y + this.SHIP_RECT_HEIGHT && currBullet.y + currBullet.BULLET_RECT_HEIGHT >= this.y;
      boolean checkHorizontally = currBullet.x + currBullet.BULLET_RECT_HEIGHT > this.x && currBullet.x < this.x + this.SHIP_RECT_WIDTH;
      if (checkVertically && checkHorizontally) {
        bullets.remove(currBullet);
        return true;
      }
    }
    return false;
  }
  boolean shipEdgeDetection() {
    if ((this.x + this.SHIP_RECT_WIDTH) >= width || (this.x) <= 0) {
      return true;
    }
    return false;
  }
}
class TimeManager {
  float laserFireTargetTime = 1f;
  float laserTimeElasped = 0f;

  float shipTimeElapsed = 0f;
  static final float SHIP_TARGET_TIME = 15f;

  static final float BULLET_COOLDOWN_TARGET = 0.7f;
  float bulletTime = 0f;
  
  int lastMillis;
  TimeManager() {
    
  }

  void updateTiming(BonusShip bonusShip) {
    int currMillis = millis();
    //Calculate the time passed then convert to seconds
    float timePassed = (currMillis - lastMillis) / 1000.0;
    laserTimeElasped += timePassed;
    bulletTime += timePassed;

    if (bonusShip == null) shipTimeElapsed += timePassed;

    lastMillis = currMillis;
  }
};
class SerialManager {
  int potValue;
  int buttonState;

  boolean checkSerial(Serial arduino) {
    if (arduino.available() > 0) {
      String data = arduino.readStringUntil('\n');
      if (data != null) {
        data = trim(data);

        if (data.equals("STOP_GAME_OVER")) {
          return true;
        }

        String[] values = split(data, ',');
        //Hardcoded because arduino code is set to send the data through the serial port with length of 2
        if (values.length == 2) {
          potValue = int(values[0]);
          buttonState = int(values[1]);
        }
      }
    }
    return false;
  }
};
class GameManager{
  //----CLASSES----
  AssetManager assets;
  Player p1;
  TimeManager time;
  SerialManager serialManager;
  Serial arduino;
  BonusShip bonusShip;
  //----PROJECTILES----
  ArrayList<Bullet> bullets;
  ArrayList<Laser> lasers;
  
  //----ALIEN RELATED VARS----
  static final float SPACE_BETWEEN = 80;
  Alien[][] alienGrid;
  int aliensRemaining;
  static final int ROWS = 4;
  static final int COLS = 8;
  boolean hitScreenEdge = false;
  float speedIncrementAmount = 1;
  static final float AMOUNT_TO_INCREMENT = 1f;
  static final float FASTEST_FIRE_SPEED = 0.3f;
  static final int INITIAL_X_OFFSET = 100;
  
  //----GENERAL GAME VARS----
  boolean activeGameOver = false;
  int score = 0;
  boolean stopGameOver = false;
  static final int ALIEN_SCORE_ON_HIT = 10;
  static final int SHIP_SCORE_ON_HIT = 100;
  
  GameManager(AssetManager t_Assets, Player t_p1, TimeManager t_time, SerialManager t_serialManager, Serial t_arduino, BonusShip t_bonusShip){
    //Using array list for easy removal and dynamic size
    bullets = new ArrayList<Bullet>();
    lasers = new ArrayList<Laser>();
    alienGrid = new Alien[ROWS][COLS];
    populateAliens();
    
    assets = t_Assets;
    p1 = t_p1;
    time = t_time;
    serialManager = t_serialManager;
    arduino = t_arduino;
    bonusShip = t_bonusShip;
  }
  
  void populateAliens() {
    for (int i = 0; i < ROWS; i++) {
      for (int j = 0; j < COLS; j++) {
        alienGrid[i][j] = new Alien(INITIAL_X_OFFSET + j * SPACE_BETWEEN, INITIAL_X_OFFSET + i * SPACE_BETWEEN);
      }
    }
    aliensRemaining = ROWS * COLS;
  }
  
  void displayScore() {
    String scoreString = "Score: " + score;
    //This part is hardcoded because through testing I thought it was a good size and spot on the screen
    textSize(30);
    fill(255, 255, 255);
    text(scoreString, 10, 10, 280, 320);
  }
  void gameOver() {
    textSize(55);
    textAlign(CENTER, CENTER);
    fill(200, 0, 0);
    text("GAME OVER", width / 2, height / 2);
    if (stopGameOver) {
      resetGame();
      stopGameOver = false;
    }
  }
  void resetGame() {
    populateAliens();
    score = 0;
    textAlign(LEFT, BASELINE);
    p1.lives = p1.PLAYER_START_LIVES;
    p1.x = p1.PLAYER_START_X;
    p1.y = p1.PLAYER_START_Y;
    bonusShip = null;
    lasers.clear();
    bullets.clear();
  }
  void handleNextRound() {
    populateAliens();
    increaseAllAlienSpeed();
    time.shipTimeElapsed = 0;
    if (time.laserFireTargetTime >= FASTEST_FIRE_SPEED) time.laserFireTargetTime -= 0.1;
    arduino.write("NEXT_ROUND\n");
    lasers.clear();
  }
  void increaseAllAlienSpeed(){
   for(int i = 0; i < ROWS; i++){
    for(int j = 0; j < COLS; j++){
      alienGrid[i][j].increaseSpeed(speedIncrementAmount);
    }
   }
   speedIncrementAmount += AMOUNT_TO_INCREMENT;
  }
  void handleFiring() {
    //Check if a bullet can be fired (hardcoded 1 because that's what is sent from the arduino)
    if (serialManager.buttonState == 1 && time.bulletTime >= time.BULLET_COOLDOWN_TARGET) {
      shootBullet();
      time.bulletTime = 0f;
    }
    //Check if a laser can be fired
    if (time.laserTimeElasped >= time.laserFireTargetTime) {
      fireLaser();
      time.laserTimeElasped = 0f;
    }
  }
  void dropAllAliensAndFlipSpeed() {
    for (int i = 0; i < ROWS; i++) {
      for (int j = 0; j < COLS; j++) {
        Alien currAlien = alienGrid[i][j];
        if (currAlien.alive) {
          currAlien.dropAndFlipSpeed();
        }
      }
    }
  }
  void fireLaser() {
    ArrayList<Alien> remainingAliens = new ArrayList<Alien>();
  
    for (int i = 0; i < ROWS; i++) {
      for (int j = 0; j < COLS; j++) {
        Alien currAlien = alienGrid[i][j];
        if (currAlien.alive) {
          remainingAliens.add(currAlien);
        }
      }
    }

    int randomIndex = int(random(remainingAliens.size()));
    Alien selectedAlien = remainingAliens.get(randomIndex);
    shootLaser(selectedAlien);
  }
  void shootLaser(Alien selectedAlien) {
    Laser newLaser = new Laser(selectedAlien.x + selectedAlien.ALIEN_SIZE / 2, selectedAlien.y + selectedAlien.ALIEN_SIZE);
    lasers.add(newLaser);
  }
  //Fires a bullet upwards from the player position
  void shootBullet() {
    Bullet newBullet = new Bullet(p1.x, p1.y);
    //Position the bullet in the middle of the player (x) and above it (y)
    newBullet.x = p1.x + (p1.PLAYER_SIZE - newBullet.BULLET_RECT_WIDTH) / 2;
    newBullet.y = p1.y - newBullet.BULLET_RECT_HEIGHT;
    bullets.add(newBullet);
  }
  void updateLasers() {
    for (int i = 0; i < lasers.size(); i++) {
      Laser currLaser = lasers.get(i);
      currLaser.translateY();
      if (p1.playerHit(currLaser)) {
        lasers.remove(i);
        p1.lives--;
        arduino.write("HIT\n");
        continue;
      }
      if (currLaser.y > height) {
        lasers.remove(i);
      } else {
        currLaser.display(assets);
      }
    }
  }
  void updateAliens() {
    checkBulletDetection();
    hitScreenEdge = false;
    
    //First check if any aliens have hit an edge, if so we need to move them all down and reverse their speed
    //This way we prevent any misalignment with each other.
    for (int i = 0; i < ROWS; i++) {
      for (int j = 0; j < COLS; j++) {
        Alien currAlien = alienGrid[i][j];
        
        //Immediates end the game if an alien is in contact with the player
        if (currAlien.touchesPlayer(p1)) {
          p1.lives = 0;
          arduino.write("INIT_GAME_OVER\n");
          return;
        }
        
        if (currAlien.alive && currAlien.alienEdgeDetection()) {
          hitScreenEdge = true;
        }
      }
    }
    if (hitScreenEdge) {
      //If one alien hits an edge they all have to move down and the speed needs to flip
      dropAllAliensAndFlipSpeed();
    }
  
    //After Adjusting for edge detection we can now move each alien across the X-axis
    for (int i = 0; i < ROWS; i++) {
      for (int j = 0; j < COLS; j++) {
        Alien currAlien = alienGrid[i][j];
        
        //properly adjust alive aliens
        if (currAlien.alive) {
          currAlien.translateX();
          currAlien.display(assets);
        }
      }
    }
  }
  void updateBullets() {
    for (int i = 0; i < bullets.size(); i++) {
      Bullet currBullet = bullets.get(i);
  
  
      currBullet.translateY();
      //if the bullet is out of bounds then we will delete it
      if (currBullet.y + currBullet.BULLET_RECT_HEIGHT < 0) {
        bullets.remove(i);
      } else {
        currBullet.display(assets);
      }
    }
  }
  
  void checkBulletDetection() {
    for (int i = 0; i < ROWS; i++) {
      for (int j = 0; j < COLS; j++) {
        Alien currAlien = alienGrid[i][j];
        if (currAlien.alive) {
          for (int k = 0; k < bullets.size(); k++) {
            Bullet currBullet = bullets.get(k);
            
            if (currAlien.isHit(currBullet)) {
              currAlien.alive = false;
              bullets.remove(k);
              score += ALIEN_SCORE_ON_HIT;
              aliensRemaining--;
              break;
            }
          }
        }
      }
    }
  }
  void handleBonusShip() {
    if (bonusShip != null) updateBonusShip();
    
    if (time.shipTimeElapsed >= time.SHIP_TARGET_TIME) {
      bonusShip = new BonusShip();
      time.shipTimeElapsed = 0;
    }
  }
  void updateBonusShip() {
    if (bonusShip.shipBulletDetection(bullets)) {
      score += SHIP_SCORE_ON_HIT;
      bonusShip = null;
      arduino.write("SPECIAL_HIT\n");
      return;
    }
    
    if (bonusShip.shipEdgeDetection()) {
      bonusShip.speed *= -1;
    }
    bonusShip.translateX();
    
    bonusShip.display(assets);
  }
  void updatePlayer(){
      p1.updateXPos(serialManager.potValue);
      p1.display(assets);
  }
  void updateSerial(){
    if (serialManager.checkSerial(arduino)) {
      stopGameOver = true;
    }
  }
}
GameManager game;
void setup() {
  //Hardcoded because through testing I thought it was a nice screen size.
  size(1000, 1000);
  
  AssetManager assets = new AssetManager();
  Player player = new Player();
  TimeManager time = new TimeManager();
  SerialManager serial = new SerialManager();
  Serial arduino = new Serial(this, Serial.list()[0], 9600);
  BonusShip bonusShip = null;

  game = new GameManager(assets, player, time, serial, arduino, bonusShip);
  
  game.time.lastMillis = millis();
}
void draw() {
  background(0);
  game.updateSerial();

  if (game.p1.lives <= 0) {
    game.gameOver();
    return;
  }

  game.time.updateTiming(game.bonusShip);
  
  
  game.updatePlayer();


  game.updateBullets();
  game.updateAliens();
  game.updateLasers();

  if (game.aliensRemaining <= 0) {
    game.handleNextRound();
  }
  game.handleFiring();
  game.handleBonusShip();
  game.displayScore();
}
