# Configuration
datafile = '../datasources/students.csv'
outdir = '../out_graphs'
width = 1200
height = 700

# Terminal settings
set terminal pngcairo transparent enhanced font "arial,10" fontscale 1.0 size width,height

# Specify comma as field separator for CSV
set datafile separator ','

# Calculate statistics for each exam
stats datafile skip 1 using 3 name "exam1"
stats datafile skip 1 using 4 name "exam2"
stats datafile skip 1 using 5 name "exam3"
stats datafile skip 1 using 6 name "final"

# Define common settings
set grid nopolar
set grid xtics nomxtics ytics nomytics noztics nomztics nortics nomrtics \
 nox2tics nomx2tics noy2tics nomy2tics nocbtics nomcbtics
set grid layerdefault lt 0 linecolor 0 linewidth 0.500, lt 0 linecolor 0 linewidth 0.500
set key fixed right top vertical Right noreverse enhanced autotitle columnhead box lt black linewidth 1.000 dashtype solid
set key opaque
set style textbox opaque margins 1.0, 1.0 fc bgnd border lt -1 linewidth 1.0
set pointsize 2
unset parametric
set xtics border in scale 0,0 mirror norotate autojustify
set xtics norangelimit
set xtics rotate by 45 right font ',8'
set ytics border in scale 0,0 mirror norotate autojustify font ',8'
set ztics border in scale 0,0 nomirror norotate autojustify
set cbtics border in scale 0,0 mirror norotate autojustify
set rtics axis in scale 0,0 nomirror norotate autojustify
set bmargin 3
set yrange [40:100] noreverse nowriteback
set style data linespoints
NO_ANIMATION = 1

# ===== Exam 1 Graph =====
set output outdir . '/exam1_scores.png'
set object 1 rect from screen 0,0 to screen 1,1 behind fillcolor rgb "white" fillstyle solid border -1
set title 'Exam 1 Scores' font ',12' textcolor rgb '#333333'
set xlabel 'Student Index' font ',10'
set ylabel 'Score' font ',10'
set key fixed right top vertical Right noreverse enhanced autotitle columnhead box lt black linewidth 1.000 dashtype solid font ',9'
set key opaque
plot datafile skip 1 using ($0+1):3:xticlabels(1) title sprintf('Exam 1 (Mean: %.2f)', exam1_mean) lc rgb "#1f77b4" pt 7

# ===== Exam 2 Graph =====
set output outdir . '/exam2_scores.png'
set title 'Exam 2 Scores' font ',12' textcolor rgb '#333333'
set xlabel 'Student Index' font ',10'
set ylabel 'Score' font ',10'
set key fixed right top vertical Right noreverse enhanced autotitle columnhead box lt black linewidth 1.000 dashtype solid font ',9'
set key opaque
plot datafile skip 1 using ($0+1):4:xticlabels(1) title sprintf('Exam 2 (Mean: %.2f)', exam2_mean) lc rgb "#ff7f0e" pt 7

# ===== Exam 3 Graph =====
set output outdir . '/exam3_scores.png'
set title 'Exam 3 Scores' font ',12' textcolor rgb '#333333'
set xlabel 'Student Index' font ',10'
set ylabel 'Score' font ',10'
set key fixed right top vertical Right noreverse enhanced autotitle columnhead box lt black linewidth 1.000 dashtype solid font ',9'
set key opaque
plot datafile skip 1 using ($0+1):5:xticlabels(1) title sprintf('Exam 3 (Mean: %.2f)', exam3_mean) lc rgb "#2ca02c" pt 7

# ===== Final Exam Graph =====
set output outdir . '/final_scores.png'
set title 'Final Exam Scores' font ',12' textcolor rgb '#333333'
set xlabel 'Student Index' font ',10'
set ylabel 'Score' font ',10'
set key fixed right top vertical Right noreverse enhanced autotitle columnhead box lt black linewidth 1.000 dashtype solid font ',9'
set key opaque
plot datafile skip 1 using ($0+1):6:xticlabels(1) title sprintf('Final Exam (Mean: %.2f)', final_mean) lc rgb "#d62728" pt 7

# ===== Combined Comparison Graph =====
set output outdir . '/all_exams_comparison.png'
set title 'Student Exam Scores Comparison' font ',12' textcolor rgb '#333333'
set xlabel 'Student Index' font ',10'
set ylabel 'Score' font ',10'
set key fixed right top vertical Right noreverse enhanced autotitle columnhead box lt black linewidth 1.000 dashtype solid font ',9'
set key opaque
plot datafile skip 1 using ($0+1):3:xticlabels(1) title sprintf('Exam 1 (Mean: %.2f)', exam1_mean) lc rgb "#1f77b4" pt 7, \
     datafile skip 1 using ($0+1):4:xticlabels(1) title sprintf('Exam 2 (Mean: %.2f)', exam2_mean) lc rgb "#ff7f0e" pt 7, \
     datafile skip 1 using ($0+1):5:xticlabels(1) title sprintf('Exam 3 (Mean: %.2f)', exam3_mean) lc rgb "#2ca02c" pt 7, \
     datafile skip 1 using ($0+1):6:xticlabels(1) title sprintf('Final Exam (Mean: %.2f)', final_mean) lc rgb "#d62728" pt 7

# Print statistics to console
print sprintf("===== Exam Statistics =====")
print sprintf("Exam 1 - Mean: %.2f, Min: %.2f, Max: %.2f, StdDev: %.2f", exam1_mean, exam1_min, exam1_max, exam1_stddev)
print sprintf("Exam 2 - Mean: %.2f, Min: %.2f, Max: %.2f, StdDev: %.2f", exam2_mean, exam2_min, exam2_max, exam2_stddev)
print sprintf("Exam 3 - Mean: %.2f, Min: %.2f, Max: %.2f, StdDev: %.2f", exam3_mean, exam3_min, exam3_max, exam3_stddev)
print sprintf("Final  - Mean: %.2f, Min: %.2f, Max: %.2f, StdDev: %.2f", final_mean, final_min, final_max, final_stddev)

set output