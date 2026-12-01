# load file of functions and check installed packages
source("scripts/functions.R")

# parse command line options
option_list = list(
  make_option(c("-E", "--email"), type="character", default=FALSE,
              help="Provide an email address to receive an email notification when the job has finished.", metavar="character"),
  make_option(c("-B", "--database"), type="character", default=FALSE,
              help="Reference database in appropriate format for dada2. See https://benjjneb.github.io/dada2/training.html for more details.", metavar="character"),
  make_option(c("-C", "--marker"), type="character", default=NULL,
              help="OPTIONAL - give the marker name adn the plot will include this info. Useful if processing multiple markers", metavar="character")

)

## Parse arguments
opt_parser = OptionParser(option_list=option_list)
opt = parse_args(opt_parser)

# get path
path<-getwd()

## read in the R objects
seqtab.nochim <- readRDS(file = paste(path, "/R_objects/06_seqtab.nochim.rds", sep=""))

## assign taxonomy
taxa <- assignTaxonomy(seqtab.nochim, opt$database, multithread=TRUE, verbose=T, tryRC = TRUE)

## get db_name to add onto output
db_name <- basename(opt$database)

## write out
library(emayili)

if (!is.null(opt$marker)) {
  csv_path <- paste0(path, "/working_data/08_", opt$marker, "_assigned_taxonomy_", db_name, ".csv")
  subject_text <- paste(opt$marker, "taxonomy assignment complete")
  body_text <- paste(opt$marker, "Taxonomy assignment")
} else {
  csv_path <- paste0(path, "/working_data/08_assigned_taxonomy_", db_name, ".csv")
  subject_text <- "taxonomy assignment complete"
  body_text <- "Taxonomy assignment"
}

write.table(taxa, file = csv_path)

email_msg <- envelope(
  to = opt$email,
  from = "neoftraining@sheffield.ac.uk", 
  subject = subject_text,
  text = body_text
) |> attachment(csv_path)

smtp <- server(host = "mailhost.shef.ac.uk", port = 25)
smtp(email_msg)

## write out R objects for use later
saveRDS(taxa, file = paste(path, "/R_objects/08_taxa.rds", sep=""))
