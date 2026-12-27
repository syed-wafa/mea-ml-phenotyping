# MEA functional phenotyping

MATLAB code for analysing multi-electrode array (MEA) recordings of neurons over time. It accompanies:

> Simkin D\*, Wafa SMA\*, et al. *Machine Learning Resolves Functional Phenotypes Across Genetically Diverse KCNQ2 Developmental and Epileptic Encephalopathy iPSC Models.* (\*equal contribution)

| Step | What it does | Run |
|---|---|---|
| 1 | Extract features from Axion MEA exports and scale them to control wells | `step1_extract_data.m` |
| 2 | Average the features of each line, test them, and draw a functional profile heatmap | `step2_functional_profiles.m`, then `step2_plot_heatmap.R` |
| 3 | Train classifiers to tell disease from control wells, and plot performance and feature importance | `step3_train_classifiers.m`, then `step3_plot_classifiers.R` |

Steps 2 and 3 both use the output of step 1. They do not depend on each other.

## Contents

- [What you need](#what-you-need)
- [Installation](#installation)
- [Step 1: Extract features](#step-1-extract-features)
- [Choose lines and features for steps 2 and 3](#choose-lines-and-features-for-steps-2-and-3)
- [Step 2: Functional profile heatmap](#step-2-functional-profile-heatmap)
- [Step 3: Supervised machine learning](#step-3-supervised-machine-learning)
- [Troubleshooting](#troubleshooting)
- [Files in this repository](#files-in-this-repository)

## What you need

**Software**

- MATLAB. The original analysis used R2026a; R2019a is the oldest version that has every function used here.
- Statistics and Machine Learning Toolbox.
- [AxionFileLoader](https://github.com/axionbio/AxionFileLoader), Axion's free MATLAB reader for `.spk` files.
- Optional: Parallel Computing Toolbox, to run step 1 and step 3 faster.
- R with the `ComplexHeatmap` and `circlize` packages (step 2 plot) and `ggplot2` (step 3 plot).

**Data**

Recordings from an Axion Maestro system. The defaults are for 48-well plates with 16 electrodes per well. Each comparison needs control wells and disease (or treated) wells **on the same plate**.

## Installation

1. Download this repository (**Code > Download ZIP**) and unzip it.
2. Download AxionFileLoader and unzip it.
3. In MATLAB, add AxionFileLoader to the path, using your own folder location:

   ```matlab
   addpath(genpath('C:\path\to\AxionFileLoader'))
   savepath
   ```

4. Check that it worked. This should print a file location, not "not found":

   ```matlab
   which AxisFile
   ```

5. In R, install the plotting packages:

   ```r
   install.packages(c("ggplot2", "circlize", "BiocManager"))
   BiocManager::install("ComplexHeatmap")
   ```

## Step 1: Extract features

### 1.1 Make one folder per plate

For **every recording day** you need three files:

| File | Where it comes from | What it contains |
|---|---|---|
| `.mat` | Neural Metrics Tool | A variable called `wellMetrics` with one value per well for each feature |
| `.csv` | Neural Metrics Tool, network burst list | Start, duration, number of spikes and number of electrodes for each network burst |
| `.spk` | AxIS | Spike times for each electrode |

Put all the files for one plate in one folder:

```
data/
  Plate 1/
    Plate1_DIV09.mat
    Plate1_DIV09.csv
    Plate1_DIV09.spk
    Plate1_DIV10.mat
    Plate1_DIV10.csv
    Plate1_DIV10.spk
    ...
  Plate 2/
    ...
```

**File names matter.** Files are matched to days by alphabetical order, so:

- Use two digits for the day: `DIV09`, not `DIV9`. Otherwise `DIV10` sorts before `DIV9`.
- Name the three file types the same way.
- Do not keep any other `.mat`, `.csv` or `.spk` files in the folder.

### 1.2 Fill in the plate map

The plate map is a small `.csv` file that says what is in each plate. Copy `plate_maps/example.csv` and edit it in Excel. Use one row per cell line per plate:

| Column | Meaning | Example |
|---|---|---|
| `line` | Name of the comparison. Starts with a letter; letters, numbers and `_` only | `lineA` |
| `genotype_id` | A number for the line | `1` |
| `plate` | Plate number | `1` |
| `folder` | Name of the plate's folder inside `data` | `Plate 1` |
| `div` | Recording days, in order, separated by spaces | `9 10 12 13` |
| `control_wells` | Control wells, separated by spaces | `A2 B2 C2 D2 E2 F2` |
| `disease_wells` | Disease or treated wells, separated by spaces | `A1 B1 C1 D1 E1 F1` |

If a plate holds two lines, give it two rows with the same `folder` and `div`.

The first and last day should be the same for all plates you plan to compare. If one plate was recorded a day early, you can enter the day it should be treated as (for example, enter 35 for a day 34 recording). Note this in your methods.

`plate_maps/kcnq2_study.csv` is the plate map from our study, as a full example.

### 1.3 Run it

1. Open `step1_extract_data.m`.
2. Edit the three lines under **Settings: files**:

   ```matlab
   data_folder    = 'data';
   plate_map_file = fullfile('plate_maps', 'example.csv');
   output_folder  = 'output';
   ```

3. Make this repository MATLAB's current folder and press **Run**.
4. **Check the file list printed for each plate.** The three files on each line must be from the same day, and that day must match the DIV shown:

   ```
   DIV 9    Plate1_DIV09.mat  |  Plate1_DIV09.csv  |  Plate1_DIV09.spk
   DIV 10   Plate1_DIV10.mat  |  Plate1_DIV10.csv  |  Plate1_DIV10.spk
   ```

The electrode-pair (STTC) calculation is the slow part. To make a quick first test, set `s.sttc_n_shifts = 1`, then set it back to 100 for real results.

### 1.4 What you get

#### `output/features_by_well.csv`

Opens in Excel, R, Prism or Python. One row per well per recording day, with these columns first and then one column per feature:

`line, plate, well, group, included, div`

- Values are as recorded: not interpolated and not scaled. **Use this file for statistics.**
- Blank cells are values that could not be calculated, for example network burst features in a well with no network bursts.
- `included` is 0 for wells with too few active electrodes on the last day. Filter these out before analysis.

#### `output/extracted_data.mat`

For the later analysis steps. Load it and pick a line and plate:

```matlab
data = load('output/extracted_data.mat');
p = data.lineA.p1;               % line "lineA", plate 1

f = find(strcmp(data.feature_names, 'mean_isi'));
control = squeeze(p.control_raw(:, f, :));   % wells x days
disease = squeeze(p.disease_raw(:, f, :));

plot(p.days, mean(control), 'b', p.days, mean(disease), 'r')
xlabel('Days in vitro'); ylabel('Mean ISI (s)'); legend('Control', 'Disease')
```

Each plate contains the fields below. Every `control_` field has a matching `disease_` field.

| Field | Contents |
|---|---|
| `days` | Day for each position in the third dimension |
| `recorded_days` | Days with a real recording; the other days are interpolated |
| `control_raw` | Feature values, wells x features x days, interpolated to every day |
| `control_scaled` | Scaled to the control mean on the last day |
| `control_norm_diff` | Scaled difference from controls on the same day. Used in steps 2 and 3 |
| `control_well_labels` | Well name for each row |
| `control_nae` | Number of active electrodes |
| `control_genotype`, `control_diffid` | `genotype_id` and `plate` for each row |
| `spk.df` | Spike times in seconds, electrodes x wells x recording days, for the whole plate |

### 1.5 How the values are calculated

**Features.** All features in the Neural Metrics `.mat` file are kept (96 in our export), and seven are added:

| Name | Meaning |
|---|---|
| `isi_cv_within_bursts` | Variability of inter-spike intervals inside single-electrode bursts (SD / mean) |
| `spike_count_fano_factor_within_bursts` | Variability of the number of spikes per burst (variance / mean) |
| `mean_inter_network_burst_interval` | Mean time from the start of one network burst to the start of the next (s) |
| `spike_frequency_per_network_burst` | Spikes per second in a network burst, averaged over bursts |
| `weighted_spike_frequency_per_network_burst` | The same, divided by the number of electrodes in the burst |
| `mean_isi` | Mean inter-spike interval, averaged over electrodes (s) |
| `mean_sttc` | Mean spike time tiling coefficient over all electrode pairs; pairs below the threshold count as 0 |

The network burst features need at least two network bursts in the well. The paper used 44 features: 37 from the Neural Metrics Tool and these seven.

**Bursts** are found with a Poisson surprise method that adapts to each electrode's firing rate. A burst has at least 4 spikes and a surprise (-log10 of the probability) of at least 3.

**Processing**, done separately for each line on each plate so that batches are not mixed:

1. Missing values are set to 0, and days between recordings are filled in by linear interpolation.
2. Wells with fewer than 8 active electrodes on the last day are excluded.
3. *Scaled value* = (value - c) / c, where c is the control mean on the last day.
4. *Scaled difference* = scaled value - mean scaled value of controls on the same day.

A scaled difference of 0 means "same as controls that day". A value of 1 means "higher than controls by an amount equal to the control mean on the last day".

If c is 0, the feature cannot be scaled and will be NaN or Inf. MATLAB shows a warning when this happens.

**Media changes affect firing.** In our recordings, activity followed the feeding schedule from about day 19. We used all recordings up to day 16 and only feeding-day recordings after that. We recommend listing only comparable recording days in the plate map.

### 1.6 Settings

These are at the top of `step1_extract_data.m`.

| Setting | Default | Change it if |
|---|---|---|
| `s.n_well_rows`, `s.n_well_cols` | 6, 8 | You use a different plate format |
| `s.n_elec_rows`, `s.n_elec_cols` | 4, 4 | You use a different plate format |
| `s.active_elec_feature` | 7 | "Number of active electrodes" is not feature 7 in your export |
| `s.min_active_elecs` | 8 | You want a stricter or looser inclusion rule |
| `s.nb_first_row` | 25 | The first network burst is on a different row in your `.csv` files |
| `s.burst_threshold` | 3 | You want stricter or looser burst detection |
| `s.sttc_window` | 0.05 s | You want a different synchrony window |
| `s.sttc_n_shifts` | 100 | You are running a quick test |
| `n_workers` | 0 | You have the Parallel Computing Toolbox (try 3) |

**Check `active_elec_feature` and `nb_first_row` against your own files before the first run**, because exports can differ between software versions. To see the order of the features in your export:

```matlab
m = load('data/Plate 1/Plate1_DIV09.mat');
fieldnames(m.wellMetrics)
```

## Choose lines and features for steps 2 and 3

Steps 2 and 3 read two small `.csv` files. You can edit both in Excel.

### Sample sheet

Lists the plates to analyse. Copy `sample_sheets/example.csv` and use one row per line per plate:

| Column | Meaning | Example |
|---|---|---|
| `line` | Same name as in the plate map | `lineA` |
| `plate` | Same number as in the plate map | `1` |
| `label` | Name to show on plots | `Line A` |

Use one plate per independent differentiation (batch). Lines are plotted in the order you list them. All plates must have the same recording days. `sample_sheets/kcnq2_dee.csv` lists the six KCNQ2-DEE lines from our study, with three batches each.

### Feature list

Lists the features to analyse. Two are included:

- `feature_lists/kcnq2_44_features.csv`: the 44 features used in the paper (the default).
- `feature_lists/example.csv`: only the seven features added in step 1. Copy it to make your own list.


| Column | Meaning | Example |
|---|---|---|
| `feature` | Name in your data, or its position in the list of names | `mean_isi` or `102` |
| `label` | Name to show on plots | `Mean ISI` |

To see all the names in your data:

```matlab
data = load('output/extracted_data.mat', 'feature_names');
disp(data.feature_names)
```

**Check the positions before using the 44-feature list.** It gives features by position (1 to 96 from the Neural Metrics export, 97 to 103 added in step 1), and the order of an export can differ between software versions. Steps 2 and 3 print each position with the name in your data and the label. If a name and label do not match, replace the number with the right name.

Features that are 0 in all controls on the last day cannot be scaled. Steps 2 and 3 stop and tell you which ones to remove.

## Step 2: Functional profile heatmap

### 2.1 Run it

1. Finish step 1, then prepare a sample sheet and a feature list.
2. Open `step2_functional_profiles.m`, set `sample_sheet` and `feature_list`, and press **Run**.
3. In R, set the working directory to this repository and run:

   ```r
   source("step2_plot_heatmap.R")
   ```

### 2.2 What you get

In `output/profiles/`:

| File | Contents |
|---|---|
| `heatmap.pdf` | One panel per line, with the feature clustering on the left. Red is higher than controls, blue is lower. A star marks a significant feature |
| `profiles.csv` | The values in the heatmap: mean scaled difference per line, feature and day |
| `statistics.csv` | p-values and q-values for each feature in each line, and for all lines pooled |

Colors stop at +/-1 by default, so stronger effects all look the same. Change `color_limit` in the R script to adjust this. To choose the panels, set `lines_to_plot`, for example `c("Line A", "Pooled")`. `Pooled` is all lines averaged together.

### 2.3 How it works

1. The scaled differences of the disease wells are averaged for each line.
2. In R, features are ordered by hierarchical clustering of all plotted lines (Euclidean distance, complete linkage), so features with similar profiles sit together.
3. Each feature is tested with a repeated measures ANOVA on **recorded days only**. It tests the effect of group (disease or control) and the group x time interaction.
4. If Mauchly's test shows that sphericity is violated (p <= 0.05), the interaction uses the Greenhouse-Geisser corrected p-value. The uncorrected value is also saved.
5. A feature gets a star if either effect passes both limits: a Bonferroni threshold of 0.05 / (2 x number of features), which is 0.00057 for 44 features, and a Benjamini-Hochberg q-value of 0.05.

The test treats each well as one observation. Wells from the same differentiation are not fully independent, so check that an effect is present in every batch before relying on it.

## Step 3: Supervised machine learning

### 3.1 Run it

1. Finish step 1, then prepare a sample sheet and a feature list.
2. Open `step3_train_classifiers.m` and set `sample_sheet` and `feature_list`.
3. For a first test, set `n_settings = 10` and press **Run**.
4. For real results, set `n_settings = 1000`. This trains 1,000 classifiers per fold per day (162,000 for six lines and 27 days), so set `n_workers` to the number of cores you have and expect a long run.
5. In R, set the working directory to this repository and run:

   ```r
   source("step3_plot_classifiers.R")
   ```

### 3.2 Settings

| Setting | Default | Meaning |
|---|---|---|
| `algorithm` | `'bagged_trees'` | `'bagged_trees'` or `'random_forest'` (see below) |
| `hold_out` | `'line'` | What each fold leaves out for validation: one whole `'line'` (disease and control pair), or one `'batch'` |
| `wells_per_group` | 6 | Wells taken from each group on each plate, so that every batch counts equally. If a plate has more, they are drawn at random |
| `n_settings` | 1000 | Random hyperparameter settings to try for each day |
| `random_seed` | 1 | Same seed, same result, with any number of workers |
| `n_workers` | 0 | Parallel workers |

**Which `algorithm` to use:** both combine many decision trees. Bagged trees consider every feature at each split, and are what the main figures in the paper use. A random forest considers only a random subset of features at each split, which makes the trees more varied and can reduce overfitting. To use it, set:

```matlab
algorithm = 'random_forest';
```

To compare the two, also change `output_folder` so that the second run does not replace the first. Use the same folder for `input_folder` and `output_file` in the R script.

**Which `hold_out` to use:** `'line'` asks whether the disease signature carries over to a patient the classifier has never seen. It needs at least two lines. With one line, use `'batch'`.

### 3.3 What you get

In `output/classifiers/`:

| File | Contents |
|---|---|
| `classifiers.pdf` | F1-score over time (mean +/- SEM across folds) above a heatmap of feature importance |
| `performance.csv` | F1-score per day, the score of each fold, and the chosen hyperparameters |
| `importance_by_day.csv` | Importance of each feature on each day |
| `importance_ranking.csv` | Features ranked by their average importance over all days |

### 3.4 How it works

A separate classifier is trained for each day:

1. **Split.** With `hold_out = 'line'` and six lines, the classifier trains on five lines and is validated on the sixth, six times over.
2. **Tune.** Random hyperparameter settings are tried, and the one with the highest mean F1-score across folds is kept.
3. **Score features.** One final classifier is trained on all wells with those settings. Importance comes from MATLAB's `predictorImportance`, which adds up how much the splits on each feature reduce Gini impurity.
4. **Scale.** Importance is scaled so that the top feature on each day equals that day's F1-score. Days on which the classifier performs poorly therefore look weaker.

| Hyperparameter | Range tried |
|---|---|
| Number of trees | 50 to 150 |
| Maximum splits | 1 to number of training wells - 1 |
| Minimum leaf size | 1 to half the number of training wells |
| Surrogate splits | 3 to 6 |
| Features considered per split | Bagged trees: all. Random forest: 1 to all |

### 3.5 Reading the results

- An F1-score of about 50% is chance level when the two groups are the same size.
- The reported F1-score belongs to the best of many settings, scored on the same folds used to choose it, so it is slightly optimistic. To confirm it, test on a batch that was never used for tuning.
- Importance shows what the classifier relied on, not the direction of change. Use the step 2 heatmap for direction.
- When two features carry the same information, importance can be shared between them, and a small change in the data can change which one ranks higher.

## Troubleshooting

| Message | What to do |
|---|---|
| `AxisFile was not found` | Add AxionFileLoader to the path (see [Installation](#installation)) |
| `found 14 .csv files but the plate map lists 15 days` | A file is missing or extra, or `div` is wrong |
| `found 47 wells from row 25 down; expected 48` | The network burst list starts on another row. Open the `.csv` and update `s.nb_first_row` |
| `no control wells passed the active electrode limit` | Check `s.active_elec_feature`, then check the recordings from the last day |
| `features are 0 in controls on the last day` | Those features cannot be scaled. Leave them out of the feature list |
| `These features are not in the data` | Names in the feature list must match `data.feature_names` exactly, and positions must not go past the end of that list |
| `was recorded on different days from the first plate` | All plates in a sample sheet need the same `div` in the plate map |
| `Only 5 control wells ... but wells_per_group is 6` | Wells were excluded in step 1. Lower `wells_per_group` or use another plate |
| R: `cannot open file 'output/...'` | Run the MATLAB step first, and set R's working directory to this repository |
| `Could not write ... Is it open in Excel?` | Close the file and run again |

## Files in this repository

```
step1_extract_data.m           Step 1
step2_functional_profiles.m    Step 2, analysis
step2_plot_heatmap.R           Step 2, plot
step3_train_classifiers.m      Step 3, analysis
step3_plot_classifiers.R       Step 3, plot
plate_maps/                    Which wells are on which plate (step 1)
sample_sheets/                 Which plates to analyse (steps 2 and 3)
feature_lists/                 Which features to analyse (steps 2 and 3)
+mea/                          Functions used by the steps
  Step 1: read_plate_map, extract_plate, read_neural_metrics,
          read_network_bursts, read_spike_times, burst_features,
          detect_bursts, spike_time_features, sttc, process_group,
          fill_days, write_feature_table, list_files, well_names
  Step 2: load_groups, test_features
  Step 3: load_groups, cluster_rows, random_settings, train_day
```

## Credits

- `sttc.m` is by Tim Sit ([organoids repository](https://github.com/Timothysit/organoids)), translated from C code by Cutts and Eglen (2014), *J Neurosci* 34:14288-14303.
- `.spk` files are read with [AxionFileLoader](https://github.com/axionbio/AxionFileLoader) by Axion BioSystems.
