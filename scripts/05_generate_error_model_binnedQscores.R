# load file of functions and check installed packages
source("scripts/functions.R")

# parse command line options
option_list = list(
  make_option(c("-E", "--email"), type="character", default=FALSE,
              help="Provide an email address to receive an email notification when the job has finished.", metavar="character"),
  make_option(c("-C", "--marker"), type="character", default=NULL,
              help="Optionally provide the marker name and the plot will be given a more informative name", metavar="character"),
  make_option(c("-Q", "--binnedQs"), type="character", default=NULL,
              help="Comma-separated list of binned quality scores (required)", metavar="character")

)

## Parse arguments
opt_parser = OptionParser(option_list=option_list)
opt = parse_args(opt_parser)

## check mandatory binned quality scores argument
if (is.null(opt$binnedQs)) {
  stop("ERROR: You must provide binned quality scores using the -Q / --binnedQs argument (e.g., -Q '2,11,25,37').", call. = FALSE)
}

# get path
path<-getwd()

## read in the lists of filtered reads
filtFs <- readRDS(file = paste(path, "/R_objects/04_fnFs.filtN.rds" ,sep=""))
filtRs <- readRDS(file = paste(path, "/R_objects/04_fnRs.filtN.rds" ,sep=""))
out <- readRDS(file = paste(path, "/R_objects/04_out.rds", sep=""))

## check that the files in filtFs and filtRs lists exist - I.e. made it through filterAndTrim
# (sometimes files can have no reads pass and it upsets the next stage)
exists <- file.exists(filtFs)

## set binned quality scores for new MiSeq i100/novaseq runs

binnedQs <- as.numeric(unlist(strsplit(opt$binnedQs, ",")))
binnedQualErrfun <- makeBinnedQualErrfun(binnedQs)


# run error rates but only on those files that exist

## learn the error rates
errF <- learnErrors(filtFs[exists], errorEstimationFunction=binnedQualErrfun, multithread = TRUE)
errR <- learnErrors(filtRs[exists], errorEstimationFunction=binnedQualErrfun, multithread = TRUE)

## write out error rates for use later
saveRDS(errF, file = paste(path,"/R_objects/05_errF.rds",sep=""))
saveRDS(errR, file = paste(path,"/R_objects/05_errR.rds",sep=""))

## write plot to file for inspection
if (!is.null(opt$marker)){
        pdf(file = paste(path,"/working_data/05_", opt$marker, "error_rate_plots.pdf", sep=""),   # The directory you want to save the file into
    width = 10, # The width of the plot in inches
    height = 10)
}

if (is.null(opt$marker)){
        pdf(file = paste(path,"/working_data/05_error_rate_plots.pdf", sep=""),   # The directory you want to save the file into
    width = 10, # The width of the plot in inches
    height = 10)
}

## generate the plots in the file above
plotErrors(errF, nominalQ = TRUE)
plotErrors(errR, nominalQ = TRUE)
dev.off()

## send email
library(emayili)

if (!is.null(opt$marker)) {
  pdf_path <- paste0("working_data/05_", opt$marker, "error_rate_plots.pdf")
  msg_text <- paste(opt$marker, "Error_rate_plots")
} else {
  pdf_path <- "working_data/05_error_rate_plots.pdf"
  msg_text <- "Error_rate_plots"
}

email_msg <- envelope(
  to = opt$email,
  from = "neoftraining@sheffield.ac.uk", # Replace with your sender address
  subject = msg_text,
  text = msg_text
) |> attachment(pdf_path)

smtp <- server(host = "mailhost.shef.ac.uk", port = 25)
smtp(email_msg)
