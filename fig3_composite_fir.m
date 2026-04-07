% fig3_composite_fir.m
%
% Reproduces Fig. 3 from:
%   Harris, Dick, Venosa, Chen — "A comparison of LTE channelizers implemented
%   with linear phase m-path recursive filters and FIR filters," Springer 2013.
%
% Fig. 3 caption: "Impulse response and frequency response of 20 MHz composite
%                  FIR filter chain"
%
% Filter chain (all FIR, symmetric about the bandwidth-limiting stage):
%
%   INPUT                                                           OUTPUT
%   192 MHz --[HB dec-2]--> 96 MHz --[3-path dec-3]--> 32 MHz
%           --[BW-LP 261]--> 32 MHz --[3-path int-3]--> 96 MHz
%           --[HB int-2]--> 192 MHz
%
%   Stage 1 : 59-tap half-band FIR,  2:1 decimation,  192 MHz input
%   Stage 2 : 33-tap 3-path FIR,     3:1 decimation,   96 MHz input
%   Stage 3 : 261-tap BW-limiting LP FIR,  no rate change, 32 MHz
%   Stage 4 : 33-tap 3-path FIR,     1:3 interpolation, 32 MHz input
%   Stage 5 : 59-tap half-band FIR,  1:2 interpolation, 96 MHz input
%
% Expected composite group delay: ~902 samples at 192 MHz (~4.69 µs)

clear; close all;

fs = 192e6;          % input / output sample rate (Hz)

% =========================================================================
% Stage 1 — 59-tap half-band FIR  (2:1 decimation, 192 → 96 MHz)
%   Passband  : 0 – 40 MHz  (0 – 0.417 normalised to Nyquist 96 MHz)
%   Stopband  : 56 – 96 MHz (0.583 – 1.0)
%   Attenuation: ≥80 dB
% =========================================================================
N1 = 58;                               % filter order  (59 taps)
h1 = firpm(N1, ...
           [0   40/96   56/96   1], ...
           [1   1       0       0], ...
           [1   40]);                  % weight ratio → stopband ripple ~40× smaller

% =========================================================================
% Stage 2 — 33-tap 3-path polyphase FIR  (3:1 decimation, 96 → 32 MHz)
%   Passband  : 0 – 10 MHz  (0 – 0.208 of Nyquist 48 MHz)
%   Stopband  : 22 – 48 MHz (alias zone for 3:1 decimation; 0.458 – 1.0)
% =========================================================================
N2 = 32;                               % filter order  (33 taps)
h2 = firpm(N2, ...
           [0   10/48   22/48   1], ...
           [1   1       0       0], ...
           [1   50]);

% =========================================================================
% Stage 3 — 261-tap bandwidth-limiting LP FIR  (at 32 MHz, Table 2)
%   fs = 32 MHz,  Nyquist = 16 MHz
%   Passband  : 0 – 9.8775 MHz  (±0.15 dB)
%   Stopband  :  –42 dB @ 10.18 MHz
%                –57 dB @ 10.98 MHz
%                –63 dB @ 16.00 MHz
%
%   Three-band firpm with weights chosen to achieve the required
%   attenuation ratios across the three stopband specifications.
% =========================================================================
N3  = 260;                             % filter order  (261 taps)
fN3 = 16e6;                            % Nyquist at 32 MHz sample rate

% Band edges (normalised to Nyquist = 16 MHz)
%   Band 1 (passband) : [0,         9.8775/16]
%   Band 2 (stop 1)   : [10.18/16,  10.98/16 ]  — must reach –42 dB
%   Band 3 (stop 2)   : [14/16,     1        ]  — must reach –63 dB
h3 = firpm(N3, ...
           [0   9.8775/16   10.18/16   10.98/16   14/16   1], ...
           [1   1            0          0           0      0], ...
           [1   100          400]);

% =========================================================================
% Build the composite single-rate equivalent impulse response at 192 MHz
%
%   The multirate cascade is converted to a single FIR at 192 MHz by
%   upsampling each stage's impulse response to the 192 MHz grid before
%   convolving.
%
%     h2_up  = h2 upsampled by 2   (brings 96 MHz filter to 192 MHz)
%     h3_up  = h3 upsampled by 6   (brings 32 MHz filter to 192 MHz)
%     h_down = conv(h1, h2_up)     — effective decimation filter at 192 MHz
%     h_comp = conv(h_down, conv(h3_up, h_down))   — full symmetric cascade
%
%   Resulting length:
%     h1       : 59 taps
%     h2_up    : 2·33–1 = 65 taps
%     h_down   : 59+65–1 = 123 taps   (peak at sample 61)
%     h3_up    : 6·261–5 = 1561 taps  (peak at sample 780)
%     h_comp   : 123+1561+123–2 = 1805 taps   (peak at sample 61+780+61 = 902)
%
%   Group delay = 902 / 192e6 ≈ 4.698 µs  (paper reports 4.69 µs)  ✓
% =========================================================================

% Upsample stage 2 to 192 MHz grid
h2_up          = zeros(1, 2*length(h2) - 1);
h2_up(1:2:end) = h2;                   % 65 taps

% Upsample stage 3 to 192 MHz grid
h3_up          = zeros(1, 6*length(h3) - 1);
h3_up(1:6:end) = h3;                   % 1561 taps

% Decimation cascade (stages 1+2) as a single filter at 192 MHz
h_down = conv(h1, h2_up);             % 123 taps

% Full symmetric cascade  (down · BW · up)
h_comp = conv(h_down, conv(h3_up, h_down));   % 1805 taps

fprintf('Composite filter: %d taps, peak at sample %d\n', ...
        length(h_comp), find(h_comp == max(h_comp), 1));
fprintf('Group delay: %.4f µs  (paper: 4.69 µs)\n', ...
        (find(h_comp == max(h_comp), 1) - 1) / fs * 1e6);

% =========================================================================
% Figure 3
% =========================================================================
figure('Name', 'Fig. 3 — Composite FIR filter chain', ...
       'Position', [80 80 820 640]);

% ── Subplot 1: Impulse response ───────────────────────────────────────────
subplot(2, 1, 1);

t_us = (0 : length(h_comp)-1) / fs * 1e6;   % time axis in µs
plot(t_us, h_comp, 'b', 'LineWidth', 0.8);
xlabel('Time (\mus)');
ylabel('Amplitude');
title('Impulse Response');
xlim([0  t_us(end)]);
grid on;

% ── Subplot 2: Frequency response ─────────────────────────────────────────
subplot(2, 1, 2);

NFFT  = 2^nextpow2(length(h_comp)) * 8;   % fine resolution (~12 kHz / bin)
H     = fft(h_comp, NFFT);
f_MHz = (0 : NFFT/2 - 1) * (fs / NFFT) / 1e6;
H_dB  = 20 * log10(abs(H(1 : NFFT/2)) + eps);

plot(f_MHz, H_dB, 'b', 'LineWidth', 0.8);
hold on;

% Spectral mask overlay — Table 1 (fs = 192 MHz) drawn as a staircase
%   Pass-band limit : +0.25 dB  for  0 – 9.8775 MHz
%   Stop-band floor : –42 dB   from 10.18 MHz
%                     –57 dB   from 10.98 MHz
%                     –67 dB   from 19.98 MHz to 96 MHz
mask_f = [0      9.8775  9.8775  10.18  10.18  10.98  10.98  19.98  96];
mask_A = [0.25   0.25   -120    -42    -120   -57    -120   -67    -67];
plot(mask_f, mask_A, 'r--', 'LineWidth', 1.2, 'DisplayName', 'Spectral mask (Table 1)');

xlabel('Frequency (MHz)');
ylabel('Magnitude (dB)');
title('Frequency Response');
ylim([-120  10]);
xlim([0  96]);
grid on;
legend({'Composite FIR response', 'Spectral mask (Table 1)'}, ...
       'Location', 'northeast');

sgtitle({'Fig. 3', ...
         'Impulse response and frequency response of 20 MHz composite FIR filter chain'}, ...
        'FontWeight', 'bold', 'FontSize', 11);
