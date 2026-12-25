// commands (type letter, press enter):
//   c  center the servo
//   j  joystick mode (press joystick button or send any char to exit)
//   i  hold center for 30 s (read idle current on the meter)
//   w  slow sweep 1000-2000 us, 3 cycles (watch the meter, note the highest reading)
//   t  step test: center -> +5 deg -> center, 20 times      (t10 = 10 deg)
//   h  hold +5 deg until you send any char (hang a load first, read the meter)   (h10 = 10 deg)
//   o  stop sending pulses (does the servo hold or go limp?)
//   l  resume pulses (goes to center)

#include <Wire.h>
#include <Adafruit_PWMServoDriver.h>

Adafruit_PWMServoDriver pca(0x40);

const uint8_t SERVO_CH = 0;
const int PIN_JX = A0;
const int PIN_SW = 2;

const int US_MIN = 1000;
const int US_MAX = 2000;
const int US_CTR = 1500;
const float US_PER_DEG = 11.1;   

int curUs = US_CTR;

void setUs(int us) {
  curUs = constrain(us, US_MIN, US_MAX);
  pca.writeMicroseconds(SERVO_CH, curUs);
}

void testIdle() {
  setUs(US_CTR);
  Serial.println("# holding center for 30 s, read the meter");
  delay(30000);
  Serial.println("# done");
}

void testSweep() {
  Serial.println("# sweep, 3 cycles");
  for (int n = 0; n < 3; n++) {
    for (int us = US_MIN; us <= US_MAX; us += 10) { setUs(us); delay(20); }
    for (int us = US_MAX; us >= US_MIN; us -= 10) { setUs(us); delay(20); }
  }
  setUs(US_CTR);
  Serial.println("# done");
}

void testStep(int deg) {
  int d = (int)(deg * US_PER_DEG);
  Serial.print("# step test, deg = "); Serial.println(deg);
  setUs(US_CTR); delay(1000);
  for (int n = 0; n < 20; n++) {
    setUs(US_CTR + d); delay(500);
    setUs(US_CTR);     delay(500);
  }
  Serial.println("# done");
}

void testHold(int deg) {
  Serial.print("# holding, deg = "); Serial.println(deg);
  Serial.println("# send any char to release");
  setUs(US_CTR + (int)(deg * US_PER_DEG));
  while (!Serial.available()) {}
  while (Serial.available()) Serial.read();
  setUs(US_CTR);
}

void joyMode() {
  Serial.println("# joystick mode");
  while (!Serial.available() && digitalRead(PIN_SW) == HIGH) {
    int x = analogRead(PIN_JX);
    int us = map(x, 0, 1023, US_MIN, US_MAX);
    if (abs(x - 512) < 40) us = US_CTR;
    setUs(us);
  }
  while (Serial.available()) Serial.read();
  delay(300);
  setUs(US_CTR);
  Serial.println("# exit joystick mode");
}

void setup() {
  Serial.begin(115200);
  Serial.setTimeout(50);
  pinMode(PIN_SW, INPUT_PULLUP);
  Wire.begin();
  Wire.beginTransmission(0x40);
  Serial.println(Wire.endTransmission() == 0 ? "# pca9685 found" : "# pca9685 NOT found, check SDA/SCL/VCC/GND");
  pca.begin();
  pca.setOscillatorFrequency(27000000);
  pca.setPWMFreq(50);
  delay(10);
  setUs(US_CTR);
  Serial.println("# commands: c j i w t h o l");
}

void loop() {
  if (!Serial.available()) return;
  char c = Serial.read();
  int n = Serial.parseInt();
  while (Serial.available()) Serial.read();
  switch (c) {
    case 'c': setUs(US_CTR); break;
    case 'j': joyMode(); break;
    case 'i': testIdle(); break;
    case 'w': testSweep(); break;
    case 't': testStep(n > 0 ? n : 5); break;
    case 'h': testHold(n > 0 ? n : 5); break;
    case 'o': pca.setPWM(SERVO_CH, 0, 4096); Serial.println("# pulses off"); break;
    case 'l': setUs(US_CTR); Serial.println("# pulses on"); break;
  }
}
