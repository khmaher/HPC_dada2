## load functions and check packages installed
source("scripts/functions.R")

# parse command line options
option_list = list(
  make_option(c("-E", "--email"), type="character", default=FALSE,
              help="Provide an email address to receive an email notification when the job has finished.", metavar="character"),
  make_option(c("-C", "--marker"), type="character", default=NULL,
              help="OPTIONAL - give the marker name adn the plot will include this info. Useful if processing multiple markers", metavar="character")
)

## Parse arguments
opt_parser = OptionParser(option_list=option_list)
opt = parse_args(opt_parser)

## get cwd
path<-getwd()

## read in the lists of cutadapt files
fnFs.cut <- readRDS(file = paste(path,"/R_objects/02_fnFs.cut.rds",sep=""))
fnRs.cut <- readRDS(file = paste(path,"/R_objects/02_fnRs.cut.rds",sep=""))

# extract sample names and write to R object
sample.names <- unname(sapply(fnFs.cut, get.sample.name))
saveRDS(sample.names, file=paste(path, "/R_objects/03_sample_names.rds", sep=""))

## write plot to file for inspection

if (!is.null(opt$marker)){
    pdf(file = paste(path,"/working_data/03_", opt$marker, "pre_trim_quality_plots.pdf", sep=""),   # The directory you want to save the file into
    width = 10, # The width of the plot in inches
    height = 10)
}

if (is.null(opt$marker)){
	pdf(file = paste(path,"/working_data/03_pre_trim_quality_plots.pdf", sep=""),   # The directory you want to save the file into
    width = 10, # The width of the plot in inches
    height = 10)
}

## inspect read quality plots
plotQualityProfile(fnFs.cut[1:2])
plotQualityProfile(fnRs.cut[1:2])
dev.off()

# email plot when complete

library(emayili)

pdf_path <- if (!is.null(opt$marker)) {
  paste0("working_data/03_", opt$marker, "pre_trim_quality_plots.pdf")
} else {
  "working_data/03_pre_trim_quality_plots.pdf"
}

email_msg <- envelope(
  to = opt$email,
  from = "kathryn.maher@sheffield.ac.uk",
  subject = ifelse(!is.null(opt$marker), paste(opt$marker, "Pre_QC_quality_plots"), "Pre_QC_quality_plots"),
  text = "Pre_QC_quality_plots attached."
) |> attachment(pdf_path)

# Replace host/port with your institution's SMTP relay (often requires no password inside the network)
smtp <- server(host = "smtp.shef.ac.uk", port = 25) 
smtp(email_msg)
