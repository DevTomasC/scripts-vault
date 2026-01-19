import time
import threading
import keyboard
import pyautogui

INTERVAL = 5  # segundos
enabled = False

def refresher():
    global enabled
    while True:
        if enabled:
            pyautogui.press('f5')
            time.sleep(INTERVAL)
        else:
            time.sleep(0.1)

def toggle():
    global enabled
    enabled = not enabled

keyboard.add_hotkey('f8', toggle)

t = threading.Thread(target=refresher, daemon=True)
t.start()

keyboard.wait()

# pip install keyboard pyautogui
