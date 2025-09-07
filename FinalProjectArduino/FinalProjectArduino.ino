/*

  Arduino Component - Space Invaders Game - Alex Imbert

  This sketch interfaces with a Processing script to create a controller that can
  be used to play a Space Invaders game.
  The hardware includes a potentiometer, a buzzer, a button, and LEDS, and they all interact
  with Processing by using the serial port. 

  Requires:
  - The Processing Script that runs the space invaders code.
  - A similar arduino setup to the attached fritzing file.
  - Serial Monitor must be closed.

  General Functionality:
  1. BIT Tests are ran, each led flashs once and the buzzer plays a tune
  2. Each time through the loop, the arduino will read the POT values and the button
  and pass that information to Processing through the serial port.
  3. The sketch will check the serial port for any incoming data from processing,
  depending what is passed through, the script will do different things, (eg. turn
  on LED, initiate game over sequence or initiate a jingle on the buzzer).
  4. The sketch will check if a game over sequence is enabled and continue it by using millis
  to prevent any code blocking.
  5.The sketch will continue the melody being played if there is one being played. This is also
  done through millis to prevent any code blocking.

*/


class Button {
  private:
    const int BUTTON_PIN;
    unsigned long lastButtonPressTime;
    const unsigned long debounceDelay;

    int lastButtonState;
    int buttonState;
  public:
    Button(int pin) : BUTTON_PIN(pin), lastButtonPressTime(0), debounceDelay(50), lastButtonState(HIGH), buttonState(HIGH){
      pinMode(BUTTON_PIN, INPUT_PULLUP);
    }
    int read(){
      // Read the current pin state
      int reading = digitalRead(BUTTON_PIN);
      
      // If the switch changed, due to noise or pressing
      if (reading != lastButtonState) {
        // Reset the debouncing timer
        lastButtonPressTime = millis();
      }
      
      // If the reading has been stable longer than the debounce delay
      if ((millis() - lastButtonPressTime) > debounceDelay) {
        if (reading != buttonState) {
          buttonState = reading;
        }
      }
      
      // Save the reading for next comparison
      lastButtonState = reading;
      
      // Return inverted value
      return buttonState == LOW ? 1 : 0;
    }
};
class Buzzer{
private:
  int BUZZER_PIN;
  unsigned int duration;
  unsigned long prevTuneTime;
  unsigned int index = 0;

  int* currentMelody = nullptr;
  unsigned int melodyLength = 0;
  bool activeTune = false;

  //static constexpr because it fixed a bug that I was having
  static constexpr int GAME_OVER_LENGTH = 7;
  static constexpr int HIT_LENGTH = 5;
  static constexpr int NEXT_ROUND_LENGTH = 5;
  static constexpr int SPECIAL_SHIP_LENGTH = 5;

  
  //preset tunes which is why it's hardcoded
  int gameOverMelody[GAME_OVER_LENGTH] = {435, 313, 370, 220, 466, 311, 196};
  int hitMelody[HIT_LENGTH] = {900, 700, 500, 300, 200};
  int nextRoundMelody[NEXT_ROUND_LENGTH] = {298, 523, 639, 753, 1037};
  int specialShipMelody[SPECIAL_SHIP_LENGTH] = {885, 992, 1165, 1339, 1779 };

public: 
  Buzzer(int pin, int dur) : BUZZER_PIN(pin), duration(dur), prevTuneTime(0){
    pinMode(BUZZER_PIN, OUTPUT);
  }
  void playMelody(int* melody, unsigned int length) {
    currentMelody = melody;
    melodyLength = length;
    index = 0;
    activeTune = true;
    prevTuneTime = millis();
  }
  void continueMelody() {
    if (!activeTune || currentMelody == nullptr) return;

    unsigned long currentMillis = millis();
    //Check if the duration has passed 
    if (currentMillis - prevTuneTime >= duration) {
      prevTuneTime = currentMillis;

      //if there is song left to be played, play it, else stop the melody
      if (index < melodyLength) {
        play(duration, currentMelody[index]);
        index++;
      } else {
        stopMelody();
      }
    }
  }
  void stopMelody() {
    activeTune = false;
    noTone(BUZZER_PIN);
    index = 0;
  }
  void play(int tempDuration, int frequency){
    tone(BUZZER_PIN, frequency, tempDuration);
  }
  void playGameOverTune() {
    playMelody(gameOverMelody, GAME_OVER_LENGTH);
  }
  void playHitTune() {
    playMelody(hitMelody, HIT_LENGTH);
  }
  void playNextRoundTune(){
    playMelody(nextRoundMelody, NEXT_ROUND_LENGTH);
  }
  void playSpecialShipTune(){
    playMelody(specialShipMelody, SPECIAL_SHIP_LENGTH);
  }
  bool isPlaying() {
    return activeTune;
  }
};

class LEDS {
private:
  const int* LED_PINS;
  const int LED_COUNT;
  unsigned long previousMillis;
  unsigned int LED_DURATION;
  int flashCount;
  int flashAmount;
  bool ledState;
public:
  LEDS(const int* pins, int count, unsigned int duration, int flashes)
      : LED_PINS(pins), LED_COUNT(count), previousMillis(0), LED_DURATION(duration), 
        flashCount(0), flashAmount(flashes), ledState(false) {
      // Initialize LEDs as outputs
      for (int i = 0; i < LED_COUNT; i++) {
        pinMode(LED_PINS[i], OUTPUT);
        digitalWrite(LED_PINS[i], LOW);
      }
  }
  void turnOn(int index) {
    if (index >= 0 && index < LED_COUNT) {
      digitalWrite(LED_PINS[index], HIGH);
    }
  }
  void turnOff(int index) {
    if (index >= 0 && index < LED_COUNT) {
      digitalWrite(LED_PINS[index], LOW);
    }
  }
  int getLEDCOUNT(){
    return this->LED_COUNT;
  }

  void flashLEDS(bool& activeGameOver, int& currentLightsOn) {
    unsigned long currentMillis = millis();
    //Check if the LED duration has passed
    if (currentMillis - previousMillis >= LED_DURATION) {
      //resetMillis
      previousMillis = currentMillis;

      //If you need to stop flashing
      if (flashCount >= flashAmount && !ledState) {
        activeGameOver = false;
        for (int i = 0; i < LED_COUNT; i++) {
          digitalWrite(LED_PINS[i], LOW);
        }
        flashCount = 0;
        currentLightsOn = 0;
        Serial.println("STOP_GAME_OVER");
      }

      for (int i = 0; i < LED_COUNT; i++) {
        digitalWrite(LED_PINS[i], ledState);
      }

      ledState = !ledState;

      if (!ledState) flashCount++;
    }
  }
};
class Potentiometer {
private:
  int POT_PIN;
  //Hardcoded because (925) max movement (925 = screen width - player size)
  int maxXValue = 925;
public:
  Potentiometer(int pin) : POT_PIN(pin){

  }
  int getCorrectedPOTValue(){
    int potValue = analogRead(POT_PIN);
    //Hardcoded Values: 
    //(0-1023) POT min and max
    //(0-925) player min and max movement (925 = screen width - player size)
    int mappedPotValue = map(potValue, 0, 1023, 0, maxXValue);
    return 925 - mappedPotValue;
  }
};
class GameManager{
private:
  int prevButtonState = LOW;
public:
  bool activeGameOver = false;
  int currentLightsOn = 0;
  void sendData(int potValue, int currentButtonReading){
    Serial.print(potValue);
    Serial.print(",");
    //Prevent holding down the button.
    if(prevButtonState == HIGH && currentButtonReading == LOW){
      Serial.println(1);
      prevButtonState = currentButtonReading;
    }else{
      Serial.println(0);
      prevButtonState = currentButtonReading;
    }
  }
  void checkIncomingData(Buzzer& buzzer, LEDS& leds){
    if(Serial.available() > 0){
      String data = Serial.readStringUntil('\n');
      data.trim();

      //Player got hit
      if(data == "HIT"){
        leds.turnOn(currentLightsOn);
        currentLightsOn++;
        //start game over sequence if all 3 lights are
        if(currentLightsOn == leds.getLEDCOUNT()){
          activeGameOver = true;
          buzzer.playGameOverTune();
        }
        else{
          buzzer.playHitTune();
        }
      }
      //Player touched alien (immediate game over!)
      if(data == "INIT_GAME_OVER"){
        activeGameOver = true;
        buzzer.playGameOverTune();
      }
      if(data == "NEXT_ROUND"){
        buzzer.playNextRoundTune();
      }
      if(data == "SPECIAL_HIT"){
        buzzer.playSpecialShipTune();
      }
    }
  }
};



//Variables to change if you want to tweak your schematic or details about the sketch
const int BUTTON_PIN = 8;
const int BUZZER_PIN = 10;
const int DELAY_BETWEEN_TUNES = 150;
const int LED_PINS[] = {11, 12, 13};
const int LED_COUNT = 3;
const int FLASH_DURATION = 500;
const int FLASH_AMOUNT = 3;
const int POT_PIN = A0;

Button button(BUTTON_PIN);
Buzzer buzzer(BUZZER_PIN, DELAY_BETWEEN_TUNES);
LEDS leds(LED_PINS, LED_COUNT, FLASH_DURATION, FLASH_AMOUNT);
Potentiometer POT(POT_PIN);
GameManager gameManager;

void setup() {
  Serial.begin(9600);
  runBITTests();
}

void loop() {
  int potValue = POT.getCorrectedPOTValue();
  int currentButtonReading = button.read();

  //Send potValue and buttonReading to processing
  gameManager.sendData(potValue, currentButtonReading);

  //Recieve any potential data from processing through serial port
  gameManager.checkIncomingData(buzzer, leds);

  //if the game is over then keep flashing the leds
  if(gameManager.activeGameOver) {
    leds.flashLEDS(gameManager.activeGameOver, gameManager.currentLightsOn);
  }
  
  //if there is a melody active keep playing it
  buzzer.continueMelody();

  //Delay is needed for button reading and POT reading 
  delay(20);
}
void runBITTests(){
  //Turn LEDS off and on
  for(int i = 0; i < leds.getLEDCOUNT(); i++){
    leds.turnOn(i);
    delay(500);
    leds.turnOff(i);
  }

  //hardcoded because it's a specific chime and it's only for the BIT test
  buzzer.play(200, 330);
  delay(200);
  buzzer.play(200, 330);
  delay(200);
  buzzer.play(200, 349);
  delay(200);
  buzzer.play(200, 392);
  delay(200);
  buzzer.play(200, 392);
  delay(200);
  buzzer.play(200, 349);
  delay(200);
  buzzer.play(200, 330);
  delay(200);
  
}
