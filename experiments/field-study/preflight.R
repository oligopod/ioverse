cat(R.version.string, "\n")
stopifnot(as.character(getRversion()) == "4.6.2", 1+1 == 2)
v <- c(antitrust="1.0.1.9011", coordination="0.1.1.9004", trade="0.9.1.9006", vertical="0.3.1.9007", financial="0.2.0.9005", antitrustBayes="0.3.0.9004", competitiontoolbox="0.9.1.9002")
for (p in names(v)){
  stopifnot(requireNamespace(p),as.character(packageVersion(p))==v[[p]],find.package(p)==file.path("/rlib",p))
  paths <- file.path("/docs",p)
  docs <- list.files(paths,recursive=TRUE,full.names=TRUE)
  counts <- sapply(c("README.md$","/help/.+txt$","/examples/.+R$","/vignettes/.+Rmd$"),function(re) sum(grepl(re,docs)))
  stopifnot(all(counts>0), all(file.access(docs,4)==0), all(file.access(docs,2)!=0), file.access(paths,2)!=0)
  cat(p,v[[p]],"README/help/examples/articles:",counts,"\n")
  if (p %in% names(v)[1:5]){
    m <- getExportedValue(p,"supportedModels")()
    stopifnot(NROW(m)>0)
    cat("registry rows:",NROW(m),"\n")
  }
}
stopifnot(inherits(antitrustBayes::bayes_model_universe(list(MC="mc_fit",B="b_fit",BF=list(fit="bf_fit",k="interior")),prior_weights=c(MC=.3,B=.4,BF=.3)), "bayes_model_universe"))
cat("Bayes documented example passed\n")
stopifnot(is.function(competitiontoolbox::ct_shiny),inherits(shiny::shinyAppDir(system.file("ct_shiny",package="competitiontoolbox",mustWork=TRUE)),"shiny.appobj"))
cat("Shiny application constructed offline\n")
guide <- readLines("/docs/case-studies.md",warn=FALSE)
stopifnot(any(grepl("PowerReviews",guide)),file.exists("/docs/ioverse/README.md"))
for (nm in c("procurement","mobileWireless","tempurSealy","cerealBounds")){
  p <- if(nm=="tempurSealy") "vertical" else "antitrust"
  d <- new.env()
  data(list=nm,package=p,envir=d)
  stopifnot(length(d[[nm]])>0,length(do.call(utils::help,list(topic=nm,package=p)))>0,
            length(readLines(file.path("/docs",p,"help",paste0(nm,".txt")),warn=FALSE))>0,
            length(readLines(file.path("/docs",p,"examples",paste0(nm,".R")),warn=FALSE))>0)
  cat("Bundled data, help and example readable:", nm,"\n")
}
stopifnot(file.access("/rlib",2)!=0, file.access("/docs",2)!=0, file.access("/work",2)==0)
stopifnot(inherits(try(socketConnection("127.0.0.1",1,open="r+",timeout=1),silent=TRUE),"try-error"))
cat("Offline R checks passed\n")
