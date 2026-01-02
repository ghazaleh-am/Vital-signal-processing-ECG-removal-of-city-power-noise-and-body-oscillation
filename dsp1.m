clc; clear; close all;

%% 1. تولید سیگنال مصنوعی ECG (Ground Truth)
% در حالت واقعی، شما دستور load('ecg_data.mat') را می‌زنید.
% اینجا ما یک سیگنال تمیز می‌سازیم و آن را آلوده می‌کنیم.

Fs = 500;                    % فرکانس نمونه‌برداری (استاندارد پزشکی: 250 تا 1000)
T = 4;                       % مدت زمان سیگنال (ثانیه)
t = 0:1/Fs:T-1/Fs;           % محور زمان

% ساخت یک تپش قلب مصنوعی (QRS Complex) با تابع Gauspuls
% این فقط شبیه‌سازی است، دیتای واقعی پیچیده‌تر است
x_clean = zeros(size(t));
heart_rate = 1; % یک تپش در ثانیه
for k = 1:round(T/heart_rate)
    pulse_center = (k-1) + 0.5;
    x_clean = x_clean + 1.2 * gauspuls(t - pulse_center, 5, 0.6); 
end

%% 2. اضافه کردن نویز (آلوده کردن سیگنال)

% الف) نویز برق شهر (50 هرتز) - Power Line Interference
noise_50hz = 0.4 * sin(2*pi*50*t);

% ب) نوسان خط زمینه (0.5 هرتز) - Baseline Wander (تنفس)
baseline_wander = 0.5 * sin(2*pi*0.5*t);

% ج) نویز سفید (نویز محیط و ماهیچه)
muscle_noise = 0.1 * randn(size(t));

% سیگنال نهایی آلوده
x_noisy = x_clean + noise_50hz + baseline_wander + muscle_noise;

%% 3. نمایش سیگنال آلوده در حوزه زمان و فرکانس
figure('Name', 'ECG Signal Analysis');

subplot(3,2,1);
plot(t, x_clean, 'g', 'LineWidth', 1.5); title('Original Clean ECG'); grid on;

subplot(3,2,2);
plot(t, x_noisy, 'r'); title('Noisy ECG Input'); grid on;

% رسم طیف فرکانسی (FFT) برای دیدن نویز 50 هرتز
L = length(t);
Y = fft(x_noisy);
P2 = abs(Y/L);
P1 = P2(1:L/2+1);
P1(2:end-1) = 2*P1(2:end-1);
f = Fs*(0:(L/2))/L;

subplot(3,2,3);
plot(f, P1); 
title('Frequency Spectrum (Look at 50Hz & 0Hz)'); 
xlabel('Frequency (Hz)'); xlim([0 100]); grid on;
% در اینجا یک قله بلند در 50 هرتز و یک قله در نزدیکی 0 می‌بینید

%% 4. طراحی فیلتر اول: Notch Filter (حذف نویز 50 هرتز)
% استفاده از فیلتر IIR برای حذف دقیق یک فرکانس خاص
% designfilt روش مدرن و حرفه‌ای طراحی فیلتر در متلب است

d_notch = designfilt('bandstopiir', ...
    'FilterOrder', 4, ...
    'HalfPowerFrequency1', 48, ... % شروع برش
    'HalfPowerFrequency2', 52, ... % پایان برش
    'DesignMethod', 'butter', ...
    'SampleRate', Fs);

% اعمال فیلتر (مهم: استفاده از filtfilt برای فاز صفر)
x_notch = filtfilt(d_notch, x_noisy);

%% 5. اصلاح شده: طراحی فیلتر دوم (High-pass) با روش IIR
% تغییر استراتژی: استفاده از IIR به جای FIR برای جلوگیری از خطای طول دیتا
% این فیلتر مرتبه بسیار پایین‌تری دارد و خطا نمی‌دهد.

d_highpass = designfilt('highpassiir', ... 
    'FilterOrder', 8, ...           % مرتبه 8 (خیلی سبک)
    'PassbandFrequency', 0.8, ...   % فرکانس عبور
    'PassbandRipple', 0.2, ...
    'SampleRate', Fs);

% اعمال فیلتر (با filtfilt فاز صفر می‌شود)
x_final = filtfilt(d_highpass, x_notch);

%% 6. نمایش نتایج نهایی
subplot(3,2,5);
plot(t, x_notch); title('After Notch Filter (50Hz Removed)'); grid on;

subplot(3,2,6);
plot(t, x_final, 'b', 'LineWidth', 1.5); 
title('Final Clean ECG (Baseline Removed)'); grid on;
hold on;
plot(t, x_clean, 'g--', 'LineWidth', 1); % مقایسه با اصل
legend('Filtered', 'Original Ground Truth');

% رسم پاسخ فرکانسی فیلترها (برای گزارش کار)
fvtool(d_notch, d_highpass); 
legend('Notch Filter (50Hz)', 'High-pass Filter (Baseline)');