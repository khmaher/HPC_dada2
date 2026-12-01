# load file of functions and check installed packages
source("scripts/functions.R")

# parse command line options
option_list = list(
  make_option(c("-E", "--email"), type="character", default=FALSE,
              help="Provide an email address to receive an email notification when the job has finished.", metavar="character"),
  make_option(c("-C", "--marker"), type="character", default=NULL,
              help="OPTIONAL - give the marker name and the plot will include this info. Useful if processing multiple markers", metavar="character")
)

## Parse arguments
opt_parser = OptionParser(option_list=option_list)
opt = parse_args(opt_parser)

# get path
path <- getwd()

## read in the R objects
out <- readRDS(file = file.path(path, "R_objects", "04_out.rds"))
dadaFs <- readRDS(file = file.path(path, "R_objects", "06_dadaFs.rds"))
dadaRs <- readRDS(file = file.path(path, "R_objects", "06_dadaRs.rds"))
mergers <- readRDS(file = file.path(path, "R_objects", "06_mergers.rds"))
seqtab.nochim <- readRDS(file = file.path(path, "R_objects", "06_seqtab.nochim.rds"))
filtFs <- readRDS(file = file.path(path, "R_objects", "04_fnFs.filtN.rds"))

# Get master list of sample names
sample.names <- unname(sapply(filtFs, get.sample.name))

# Helper function to safely extract read counts by sample name and fill missing with 0
align_counts <- function(counts, target_samples) {
  # Strip file extensions if present in names so they match sample.names
  clean_names <- unname(sapply(names(counts), get.sample.name))
  names(counts) <- clean_names
  
  aligned <- counts[target_samples]
  aligned[is.na(aligned)] <- 0
  return(as.numeric(aligned))
}

# Build the tracking table using name matching
track <- cbind(
  input     = align_counts(setNames(out[, 1], rownames(out)), sample.names),
  filtered  = align_counts(setNames(out[, 2], rownames(out)), sample.names),
  denoisedF = align_counts(sapply(dadaFs, getN), sample.names),
  denoisedR = align_counts(sapply(dadaRs, getN), sample.names),
  merged    = align_counts(sapply(mergers, getN), sample.names),
  nochim    = align_counts(rowSums(seqtab.nochim), sample.names)
)

rownames(track) <- sample.names

# Write table and send email
prefix <- ifelse(!is.null(opt$marker), paste0("07_", opt$marker), "07_")
out_file <- file.path(path, "working_data", paste0(prefix, "track_reads_table.csv"))
subject <- trimws(paste(opt$marker, "Track reads table"))

write.table(track, file = out_file)

if (!isFALSE(opt$email)) {
  email_plot_command <- sprintf('echo "%s" | mail -s "%s" -a "%s" %s', subject, subject, out_file, opt$email)
  system(email_plot_command)
}


# send email

library(emayili)

if (!is.null(opt$marker)) {
  csv_path <- paste0(path, "/working_data/07_", opt$marker, "track_reads_table.csv")
  msg_text <- paste(opt$marker, "Track reads table")
} else {
  csv_path <- paste0(path, "/working_data/07_track_reads_table.csv")
  msg_text <- "Track reads table"
}

write.table(track, file = csv_path)

email_msg <- envelope(
  to = opt$email,
  from = "neoftraining@sheffield.ac.uk", 
  subject = msg_text,
  text = msg_text
) |> attachment(csv_path)

smtp <- server(host = "mailhost.shef.ac.uk", port = 25)
smtp(email_msg)

