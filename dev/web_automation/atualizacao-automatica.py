"""Aperta F5 a cada poucos segundos. F8 liga e desliga.

Requisito: pip install keyboard pyautogui
(no Linux o módulo keyboard exige root)
"""

import threading
import time

import keyboard
import pyautogui

INTERVALO_SEGUNDOS = 5
TECLA_ALTERNAR = "f8"

ligado = threading.Event()


def atualizar_em_loop():
    while True:
        if ligado.is_set():
            pyautogui.press("f5")
            time.sleep(INTERVALO_SEGUNDOS)
        else:
            time.sleep(0.1)


def alternar():
    if ligado.is_set():
        ligado.clear()
        print("pausado")
    else:
        ligado.set()
        print("ativo")


def main():
    keyboard.add_hotkey(TECLA_ALTERNAR, alternar)
    threading.Thread(target=atualizar_em_loop, daemon=True).start()

    print(f"{TECLA_ALTERNAR.upper()} liga/desliga o F5 automático a cada {INTERVALO_SEGUNDOS}s. Ctrl+C sai.")
    keyboard.wait()


if __name__ == "__main__":
    main()
