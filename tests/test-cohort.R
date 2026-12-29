# Check compatible source versions and all required dependency minima.
source("tools/update-requirements.R")
update_requirements(commandArgs(TRUE)[[1L]], check = TRUE)
cat("Source versions and required dependency minima agree with the installer.\n")
