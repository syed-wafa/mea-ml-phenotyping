# Step 3: Draw classifier performance and feature importance
# Run step3_train_classifiers.m first, then run this from the repository folder.

library(ggplot2)

# Settings ---------------------------------------------------------------
input_folder <- "output/classifiers"
output_file  <- "output/classifiers/classifiers.pdf"
width  <- 8             # inches
height <- 9

# Load -------------------------------------------------------------------
performance <- read.csv(file.path(input_folder, "performance.csv"))
importance  <- read.csv(file.path(input_folder, "importance_by_day.csv"))
features <- unique(importance$feature[order(importance$order)])
importance$feature <- factor(importance$feature, levels = rev(features))

# Plot -------------------------------------------------------------------
days <- scale_x_continuous(limits = range(performance$day) + c(-0.5, 0.5), expand = c(0, 0))

top <- ggplot(performance, aes(day, f1)) +
  geom_hline(yintercept = 50, linetype = "dashed", color = "grey50") +
  geom_ribbon(aes(ymin = pmax(f1 - f1_sem, 0), ymax = pmin(f1 + f1_sem, 100)),
              fill = "#D01C8B", alpha = 0.25) +
  geom_line(color = "#D01C8B", linewidth = 0.8) +
  coord_cartesian(ylim = c(0, 100)) +
  days +
  labs(x = NULL, y = "F1-score (%)") +
  theme_classic(base_size = 11)

bottom <- ggplot(importance, aes(day, feature, fill = importance)) +
  geom_tile() +
  days +
  scale_fill_gradientn(
    colors = c("#313695", "#4575b4", "#74add1", "#abd9e9", "#e0f3f8", "#ffffff",
               "#fee090", "#fdae61", "#f46d43", "#d73027", "#a50026"),
    limits = c(0, 100), name = "Importance (scaled to F1)") +
  labs(x = "Days in vitro", y = NULL) +
  theme_minimal(base_size = 11) +
  theme(panel.grid = element_blank(), legend.position = "bottom")

# Stack the two plots so that the days line up
combined <- rbind(ggplotGrob(top), ggplotGrob(bottom), size = "max")
panels <- combined$layout$t[grepl("^panel", combined$layout$name)]
combined$heights[panels] <- grid::unit(c(1, 4), "null")

pdf(output_file, width = width, height = height)
grid::grid.draw(combined)
invisible(dev.off())
message("Saved ", output_file)
