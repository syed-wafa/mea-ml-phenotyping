# Step 2: Draw the functional profile heatmap
# Run step2_functional_profiles.m first, then run this from the repository folder.

library(ComplexHeatmap)
library(circlize)

# Settings ---------------------------------------------------------------
input_folder <- "output/profiles"
output_file  <- "output/profiles/heatmap.pdf"
lines_to_plot <- NULL   # NULL = every line; or for example c("Line A", "Pooled")
color_limit   <- 1      # values beyond +/- this limit get the darkest color
font_size     <- 9
width  <- 14            # inches
height <- 9

# Load -------------------------------------------------------------------
profiles <- read.csv(file.path(input_folder, "profiles.csv"))
stats    <- read.csv(file.path(input_folder, "statistics.csv"))
if (is.null(lines_to_plot)) lines_to_plot <- setdiff(unique(profiles$line), "Pooled")
unknown <- setdiff(lines_to_plot, profiles$line)
if (length(unknown) > 0) stop("Not in profiles.csv: ", paste(unknown, collapse = ", "))

features <- unique(profiles$feature)
days     <- sort(unique(profiles$day))

# One matrix per line: features in rows, days in columns
matrices <- lapply(lines_to_plot, function(name) {
  d <- profiles[profiles$line == name, ]
  m <- matrix(NA_real_, length(features), length(days), dimnames = list(features, days))
  m[cbind(match(d$feature, features), match(d$day, days))] <- d$scaled_difference
  m
})

# Cluster the features on all plotted lines together
clusters <- hclust(dist(do.call(cbind, matrices)), method = "complete")

# Plot -------------------------------------------------------------------
colors <- colorRamp2(
  seq(-color_limit, color_limit, length.out = 11),
  c("#313695", "#4575b4", "#74add1", "#abd9e9", "#e0f3f8", "#ffffff",
    "#fee090", "#fdae61", "#f46d43", "#d73027", "#a50026"))
text <- grid::gpar(fontsize = font_size)
day_labels <- ifelse(days %% 5 == 0, days, "")

panels <- HeatmapList()
for (i in seq_along(lines_to_plot)) {
  s <- stats[stats$line == lines_to_plot[i], ]
  significant <- s$significant[match(features, s$feature)] %in% 1
  panels <- panels + Heatmap(
    matrices[[i]],
    col = colors,
    cluster_rows = clusters,
    row_dend_reorder = FALSE,
    cluster_columns = FALSE,
    column_title = lines_to_plot[i],
    column_title_gp = grid::gpar(fontsize = font_size + 2, fontface = "bold"),
    column_labels = day_labels,
    column_names_rot = 0,
    column_names_centered = TRUE,
    column_names_gp = text,
    row_names_gp = text,
    row_names_max_width = max_text_width(features, gp = text),
    border = TRUE,
    right_annotation = rowAnnotation(
      stars = anno_text(ifelse(significant, "*", ""),
                        gp = grid::gpar(fontsize = font_size + 5)),
      show_annotation_name = FALSE),
    show_heatmap_legend = i == 1,
    heatmap_legend_param = list(
      title = "Scaled difference",
      at = c(-color_limit, 0, color_limit),
      labels = c(paste0("<=-", color_limit), "0", paste0(">=", color_limit)),
      border = "black"))
}

pdf(output_file, width = width, height = height)
draw(panels, row_dend_side = "left", ht_gap = grid::unit(1, "mm"))
invisible(dev.off())
message("Saved ", output_file)
