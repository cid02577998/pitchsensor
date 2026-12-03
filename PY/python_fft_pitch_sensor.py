import math
import struct
import time

import numpy as np
import matplotlib.pyplot as plt
import serial


PORT = "COM4"
BAUD = 2000000
SAMPLE_RATE = 8000
FFT_SIZE = 8192
PLOT_EVERY = 0.1
TIMELINE_SECONDS = 120
NOTES = ["C", "C#", "D", "D#", "E", "F", "F#", "G", "G#", "A", "A#", "B"]
HEADER = struct.Struct("<4sBBHHHB")


def read_frame(buffer):
    while True:
        start = buffer.find(b"GTUN")
        if start == -1:
            if len(buffer) > 3:
                del buffer[:-3]
            return None

        del buffer[:start]
        if len(buffer) < HEADER.size:
            return None

        magic, version, sequence, fs, count, rise_hz, pic_note = HEADER.unpack_from(buffer)
        if version != 1 or fs != 8000 or count not in (512, 1024):
            del buffer[0]
            continue

        end = HEADER.size + count
        if len(buffer) < end + 1:
            return None

        raw = bytes(buffer[HEADER.size:end])

        check = 0
        for byte in raw:
            check = check ^ byte
        if check != buffer[end]:
            del buffer[0]
            continue

        del buffer[:end + 1]
        samples = np.frombuffer(raw, dtype=np.int8).copy()
        return sequence, samples

def find_peaks(frequencies, spectrum):
    possible = []
    for i in range(1, len(spectrum) - 1):
        if 82 <= frequencies[i] <= 3500:
            if spectrum[i] >= spectrum[i - 1] and spectrum[i] > spectrum[i + 1]:
                possible.append(i)

    if not possible:
        return []

    strongest = max(spectrum[i] for i in possible)
    noise = np.median(spectrum[(frequencies >= 65) & (frequencies <= 3500)])
    minimum = max(0.08 * strongest, 4 * noise)
    possible.sort(key=lambda i: spectrum[i], reverse=True)

    peaks = []
    for i in possible:
        if spectrum[i] < minimum:
            continue

        a = math.log(max(spectrum[i - 1], 1e-12))
        b = math.log(max(spectrum[i], 1e-12))
        c = math.log(max(spectrum[i + 1], 1e-12))
        offset = 0
        if abs(a - 2 * b + c) > 1e-12:
            offset = 0.5 * (a - c) / (a - 2 * b + c)
            offset = max(-0.5, min(0.5, offset))

        hz = (i + offset) * (frequencies[1] - frequencies[0])
        if all(abs(hz - old_hz) >= 8 for old_hz, amp in peaks):
            peaks.append((hz, float(spectrum[i])))
        if len(peaks) >= 24:
            break
    return peaks


def find_frequency(peaks):
    if not peaks:
        return math.nan

    largest = max(amp for hz, amp in peaks)
    strong = [(hz, amp) for hz, amp in peaks if amp >= 0.12 * largest]

    guesses = []
    for hz, amp in strong[:16]:
        for harmonic in range(1, 9):
            guess = hz / harmonic
            if 82 <= guess <= 1320:
                guesses.append(guess)

    best_hz = math.nan
    best_score = -999

    for guess in guesses:
        matches = {}
        for harmonic in range(1, 9):
            expected = guess * harmonic
            if expected > 3500:
                break

            tolerance = max(6.5, 0.012 * expected)
            nearest = None
            for hz, amp in strong:
                difference = abs(hz - expected)
                if difference <= tolerance:
                    if nearest is None or difference < nearest[0]:
                        nearest = (difference, amp)
            if nearest is not None:
                matches[harmonic] = nearest[1] / largest

        if not matches:
            continue

        count = len(matches)
        direct = matches.get(1, 0)
        weighted = 0
        for harmonic, amp in matches.items():
            weighted += amp / math.sqrt(harmonic)

        score = 2.5 * count + 1.3 * weighted + 1.8 * direct
        if count == 1 and direct == 0:
            score -= 3
        if score > best_score:
            best_score = score
            best_hz = guess

    return best_hz


def analyse(samples):
    signal = samples.astype(float)
    signal = signal - np.mean(signal)
    signal = signal * np.hanning(len(signal))
    spectrum = abs(np.fft.rfft(signal, n=FFT_SIZE))
    frequencies = np.fft.rfftfreq(FFT_SIZE, 1 / SAMPLE_RATE)
    hz = find_frequency(find_peaks(frequencies, spectrum))
    return hz, frequencies, spectrum


def get_note(hz):
    if not math.isfinite(hz) or hz <= 0:
        return "--", math.nan, math.nan
    midi = 69 + 12 * math.log2(hz / 440)
    nearest = round(midi)
    note = NOTES[nearest % 12] + str(nearest // 12 - 1)
    cents = 100 * (midi - nearest)
    return note, cents, midi


def send_frequency(port, sequence, hz):
    if math.isfinite(hz) and 0 <= hz <= 65534:
        value = round(hz)
    else:
        value = 65535

    low = value & 255
    high = (value >> 8) & 255
    check = sequence ^ low ^ high ^ 0xA5
    port.write(b"FF" + bytes([sequence, low, high, check]))


def main():
    plt.ion()
    fig, (ax_fft, ax_notes) = plt.subplots(2, 1, figsize=(11, 7))
    fig.subplots_adjust(hspace=0.35, top=0.88, bottom=0.10)
    title = fig.suptitle("Waiting for guitar signal...", fontsize=16)

    fft_line, = ax_fft.plot([], [])
    fundamental_line = ax_fft.axvline(0, color="gray", linestyle="--", linewidth=1.5)
    fundamental_line.set_visible(False)
    ax_fft.set(title="FFT Spectrum", xlabel="Frequency (Hz)", ylabel="Magnitude", xlim=(0, 1600))
    ax_fft.grid(alpha=0.2)

    dots = ax_notes.scatter([], [], s=16, color="0.25")
    ticks = [40, 45, 50, 55, 59, 64, 69, 74, 79, 83, 88]
    names = [NOTES[n % 12] + str(n // 12 - 1) for n in ticks]
    ax_notes.set(ylim=(39.5, 88.5), xlim=(0, TIMELINE_SECONDS),
                 xlabel="Time (seconds)", ylabel="Note", title="Note Timeline")
    ax_notes.set_yticks(ticks, names)
    ax_notes.grid(alpha=0.2)

    buffer = bytearray()
    points = []
    cycle = 0
    last_draw = 0
    start = time.monotonic()

    print("Listening on", PORT, "at", BAUD, "baud. Press Ctrl+C to stop.")
    try:
        with serial.Serial(PORT, BAUD, timeout=0.02) as port:
            port.reset_input_buffer()
            while True:
                buffer.extend(port.read(port.in_waiting or 1))
                frame = read_frame(buffer)
                if frame is None:
                    elapsed = time.monotonic() - start
                    new_cycle = int(elapsed // TIMELINE_SECONDS)
                    if new_cycle != cycle:
                        points = []
                        cycle = new_cycle
                        dots.set_offsets(np.empty((0, 2)))
                        fig.canvas.draw_idle()
                    plt.pause(0.001)
                    continue

                sequence, samples = frame
                hz, frequencies, spectrum = analyse(samples)
                send_frequency(port, sequence, hz)

                note, cents, midi = get_note(hz)
                elapsed = time.monotonic() - start
                new_cycle = int(elapsed // TIMELINE_SECONDS)
                if new_cycle != cycle:
                    points = []
                    cycle = new_cycle

                if math.isfinite(midi) and 40 <= midi <= 88:
                    points.append((elapsed % TIMELINE_SECONDS, midi))

                if math.isfinite(cents):
                    state = "IN TUNE" if abs(cents) <= 5 else "SHARP" if cents > 0 else "FLAT"
                    text = "%s  |  %.2f Hz  |  %+.1f cents  |  %s" % (note, hz, cents, state)
                else:
                    text = "NO PITCH"
                print(text)

                if elapsed - last_draw >= PLOT_EVERY:
                    title.set_text(text)
                    visible = frequencies <= 1600
                    fft_line.set_data(frequencies[visible], spectrum[visible])
                    if math.isfinite(hz):
                        fundamental_line.set_xdata([hz, hz])
                        fundamental_line.set_visible(True)
                    else:
                        fundamental_line.set_visible(False)
                    ax_fft.set_ylim(0, max(1, float(np.max(spectrum[visible])) * 1.1))
                    dots.set_offsets(np.array(points).reshape(-1, 2))
                    fig.canvas.draw_idle()
                    plt.pause(0.001)
                    last_draw = elapsed

    except KeyboardInterrupt:
        print("Stopped.")
    finally:
        plt.ioff()
        plt.show()


if __name__ == "__main__":
    main()
