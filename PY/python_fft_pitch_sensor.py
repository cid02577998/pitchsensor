import math
import struct
import time
import numpy as np
import matplotlib.pyplot as plt
import serial
from data_logger import DataLogger

PORT = "COM4"
BAUD = 2000000
SAMPLE_RATE = 7956.78
FFT_SIZE = 8192
PLOT_TIME = 0.1
TIMELINE_SECONDS = 120
NOTES = ["C", "C#", "D", "D#", "E", "F", "F#", "G", "G#", "A", "A#", "B"]
HEADER = struct.Struct("<4sBBHHHB")
REFERENCE_HZ = 0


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
    fig, (ax_tune, ax_fft, ax_notes) = plt.subplots(3, 1, figsize=(11, 8),gridspec_kw={"height_ratios": [0.5, 2, 2.2]})

    fig.subplots_adjust(hspace=0.65, top=0.88, bottom=0.10)
    ax_tune.set_xlim(-55, 55)
    ax_tune.set_ylim(-0.3, 0.6)
    ax_tune.set_yticks([])
    ax_tune.set_xticks([-50, -25, 0, 25, 50])
    ax_tune.set_xlabel("Cents")

    ax_tune.plot([-50, -5], [0, 0], color="orange", linewidth=12)
    ax_tune.plot([-5, 5], [0, 0], color="green", linewidth=12)
    ax_tune.plot([5, 50], [0, 0], color="red", linewidth=12)

    tune_marker, = ax_tune.plot([0], [0.25], "v", color="black", markersize=12)
    tune_marker.set_visible(False)

    fft_line, = ax_fft.plot([], [])
    fundamental_line = ax_fft.axvline(
        0, color="gray", linestyle="--", linewidth=1.5,
        label="Fundamental Frequency"
    )

    ax_fft.legend(loc="upper right", handlelength=2.5)

    fundamental_line.set_visible(False)
    ax_fft.set(title="FFT Spectrum", xlabel="Frequency (Hz)", ylabel="Magnitude", xlim=(0, 1600))
    ax_fft.legend(loc="upper right")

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
    logger = DataLogger(reference_hz=REFERENCE_HZ,sample_rate=SAMPLE_RATE)
    with serial.Serial(PORT, BAUD, timeout=0.02) as port:
        port.reset_input_buffer()

        while plt.fignum_exists(fig.number):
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
            logger.save(elapsed, samples, frequencies, spectrum, hz)

            new_cycle = int(elapsed // TIMELINE_SECONDS)
            if new_cycle != cycle:
                points = []
                cycle = new_cycle

            if math.isfinite(midi) and 40 <= midi <= 88:
                points.append((elapsed % TIMELINE_SECONDS, midi))

            if math.isfinite(cents):
                if abs(cents) <= 5:
                    state = "IN TUNE"
                elif cents > 0:
                    state = "SHARP"
                else:
                    state = "FLAT"

                text = "%s  |  %.2f Hz  |  %+.1f cents  |  %s" % (note, hz, cents, state)
            else:
                text = "NO PITCH"

            if elapsed - last_draw >= PLOT_TIME:
                if math.isfinite(cents):
                    position = max(-50, min(50, cents))
                    tune_marker.set_data([position], [0.25])
                    tune_marker.set_visible(True)
                else:
                    tune_marker.set_visible(False)

                visible = frequencies <= 1600
                fft_line.set_data(frequencies[visible], spectrum[visible])
                ax_fft.set_ylim(
                    0, max(1, float(np.max(spectrum[visible])) * 1.1)
                )

                if math.isfinite(hz):
                    fundamental_line.set_xdata([hz, hz])
                    fundamental_line.set_visible(True)
                else:
                    fundamental_line.set_visible(False)

                dots.set_offsets(np.array(points).reshape(-1, 2))
                fig.suptitle(text, fontsize=14)
                fig.canvas.draw_idle()
                plt.pause(0.001)
                last_draw = elapsed

    logger.close()
    plt.ioff()


if __name__ == "__main__":
    main()