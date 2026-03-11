# 1. Install necessary packages (Run these lines once if you don't have them)
if (!requireNamespace("BiocManager", quietly = TRUE)) install.packages("BiocManager")
BiocManager::install(c("phyloseq", "ANCOMBC"))
install.packages("readxl")
install.packages("dplyr")
install.packages("Matrix")
install.packages("CVXR")

# 1. Delete the corrupted package
remove.packages("CVXR")

# 2. Use BiocManager to install the correct, synchronized versions
if (!requireNamespace("BiocManager", quietly = TRUE)) {
  install.packages("BiocManager")
}

# Force update CVXR and ANCOMBC using Bioconductor's servers
BiocManager::install(c("CVXR", "ANCOMBC"), force = TRUE, update = TRUE, ask = FALSE)

# 3. Load the library
library(ANCOMBC)
# 2. Load Libraries
library(readxl)
library(phyloseq)
library(ANCOMBC)
library(dplyr)

# 3. Load Data
# Replace with your actual file path
file_path <- "/Users/kayadetunji/Downloads/soil MB/raw data_taxonomy_CFC.xlsx" 
tax_data <- read_excel(file_path, sheet = "taxonomy")

# 4. Define Samples (Matching your Python setup for Rhizosphere)
healthy_samples <- c("GZ1", "GZ2", "GZ3", "GZ4")
degraded_samples <- c("AG1", "AG2", "AG3", "AG4")
all_samples <- c(healthy_samples, degraded_samples)

# 5. Extract Count Matrix
# Keep only the rows/columns we need, and aggregate to Genus level to match MDSS
count_df <- tax_data %>%
  group_by(genus) %>%
  summarise(across(all_of(all_samples), sum)) %>%
  filter(!is.na(genus)) # Remove unclassified genera

# Convert to a matrix for phyloseq
count_matrix <- as.matrix(count_df[, -1])
rownames(count_matrix) <- count_df$genus

# 6. Create Metadata
metadata <- data.frame(
  SampleID = all_samples,
  Condition = ifelse(all_samples %in% healthy_samples, "Healthy", "Degraded")
)
rownames(metadata) <- metadata$SampleID

# Make Condition a factor with "Healthy" as the reference level
metadata$Condition <- factor(metadata$Condition, levels = c("Healthy", "Degraded"))

# 7. Construct Phyloseq Object
OTU <- otu_table(count_matrix, taxa_are_rows = TRUE)
META <- sample_data(metadata)
physeq <- phyloseq(OTU, META)

# 8. Run ANCOM-BC
print("Running ANCOM-BC...")
ancom_out <- ancombc(
  phyloseq = physeq, 
  formula = "Condition", 
  p_adj_method = "fdr", 
  prv_cut = 0.10, # Drop taxa present in < 10% of samples
  lib_cut = 0, 
  group = "Condition", 
  struc_zero = TRUE, 
  neg_lb = TRUE, 
  tol = 1e-5, 
  max_iter = 100, 
  conserve = TRUE, 
  alpha = 0.05
)

# 9. Extract and Save Results
res <- ancom_out$res
results_df <- data.frame(
  Genus = rownames(res$lfc),
  LogFoldChange = res$lfc$ConditionDegraded,
  StandardError = res$se$ConditionDegraded,
  W_Statistic = res$W$ConditionDegraded,
  P_Value = res$p_val$ConditionDegraded,
  FDR_Adjusted_P = res$q_val$ConditionDegraded,
  Is_Significant = res$diff_abn$ConditionDegraded
)

# Sort by significance and LogFoldChange
results_df <- results_df %>% arrange(FDR_Adjusted_P, desc(abs(LogFoldChange)))

# Save to CSV for Supplementary Table S5
write.csv(results_df, "Table_S5_ANCOMBC_Results.csv", row.names = FALSE)
print("ANCOM-BC complete! Results saved to Table_S5_ANCOMBC_Results.csv")