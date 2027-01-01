##################################################
## R scripts for BioStatFlow
##
## Author: Daniel Jacob, djacob@bordeaux.inra.fr
## UMR 1332 BFP, INRA Villenave d'Ornon
##
## License: GNU GPL (>= 2)
###################################################

IMGTYPE <- "png"

MAXLIMIT_EDGES <- 1000
PNGLIMIT_EDGES <- 500

VS <- 4
COLS <- c('Green','Red')

LS <- 1
CHARGE <- -30

#-----------------------------------------------
 suppressMessages(library(igraph))
 suppressMessages(library(networkD3))
 suppressMessages(library(magrittr))
 suppressMessages(library(htmlwidgets))
#-----------------------------------------------

net_plot <- function(netData, vertice_colors=NULL, link_colors=NULL, fontSize=NULL, charge=NULL, legendGraph=NULL, OUTFILE="NET_Graph.html")
{
   Vertices <- unique(sort(c( unique(sort(as.vector(netData[,1]))),  unique(sort(as.vector(netData[,2]))) )))
   V_size <- length(Vertices)
   E_size <- dim(netData)[1]
   Nodesize <- simplify2array(lapply( 1:V_size, function(x) { sum(Vertices[x] == c(as.vector(netData[,1]), as.vector(netData[,2])))^2 }))

   L1<-simplify2array(lapply( 1:E_size, function(x) { which( as.vector(netData[,1])[x]==Vertices) }))
   L2<-simplify2array(lapply( 1:E_size, function(x) { which( as.vector(netData[,2])[x]==Vertices) }))
   
   if (is.null(vertice_colors) || nlevels(as.factor(vertice_colors))<2) {
       group=rep(1,V_size)
       ColourScale <- JS("force.alpha(1); force.restart(); d3.scaleOrdinal(d3.schemeCategory10);")
   } else {
       group <- as.numeric(as.factor(vertice_colors))
       g <- sort(unique(group))
       ColourScale <- paste0('force.alpha(1); force.restart(); d3.scaleOrdinal().domain(["',g[1],'"')
              for (i in 2:length(g)) ColourScale <- paste0(ColourScale,',"',g[i],'"')
       ColourScale <- paste0(ColourScale,']).range(["',levels(as.factor(vertice_colors))[1],'"')
              for (i in 2:length(g)) ColourScale <- paste0(ColourScale,',"',levels(as.factor(vertice_colors))[i],'"')
       ColourScale <- paste0(ColourScale,']);')
       ColourScale <- JS(ColourScale)
#cat(ColourScale,"\n")
   }
   if (is.null(link_colors))   { link_colors <- rep('Red', E_size); link_colors[which(netData$Corr<0)] <- 'Green' }
   if (is.null(fontSize))      { fontSize <- 10+5*(LS-1) }
   if (is.null(charge))        { charge <- min(-10, round(CHARGE*min(exp(E_size/V_size),30))) }

   # Width adjustment
   cormin <- min(abs(netData$Corr)); cormax <- max(abs(netData$Corr)); k1 <- 1- 4*cormin/(cormax-cormin); k2 <- 4/(cormax-cormin);
   Links <- data.frame( source=(L1-1), target=(L2-1), value=k1 + k2*abs(netData$Corr) )
   Nodes <- data.frame( name=Vertices, group=group, size=Nodesize )

   fn <- forceNetwork(Links = Links, Nodes = Nodes, Source = "source", Target = "target", 
                Value = "value", NodeID = "name", Group = "group", 
                Nodesize="size", fontSize=fontSize, linkColour=link_colors, charge=charge, colourScale = ColourScale,
                linkWidth = JS(paste0("function(d) { return d.value; }")),
                opacity = 0.99, opacityNoHover = 0.8, bounded=TRUE, zoom = TRUE, arrows=FALSE)  %>% saveNetwork(file = OUTFILE)
   onRender(fn, "function(el,x) { d3.selectAll('.node').on('mouseover', null); }")

   if ( ! is.null(legendGraph) && nchar(legendGraph)>0 ) {
      legendGraph <- paste0(legendGraph, "<br><br>Nodes=",V_size,"<br>Edges=",E_size)
      cmd <- paste0("sed -i -e \"s/<\\/body>/<h4>",legendGraph,"<\\/h4><\\/body>/\" ", OUTFILE )
      system(cmd, intern=T)
   }
}

# Override the NetDiff::llply function due to the need to save the several children pids
llply <- function (.data, .fun = NULL, ..., .progress = "none", .inform = FALSE, .parallel = FALSE, .paropts = NULL)
{
    if (is.null(.fun))
        return(as.list(.data))
    if (is.character(.fun) || is.list(.fun))
        .fun <- each(.fun)
    if (!is.function(.fun))
        stop(".fun is not a function.")
    if (!inherits(.data, "split")) {
        pieces <- as.list(.data)
        fast_path <- .progress == "none" && !.inform && !.parallel
        if (fast_path) {
            return(structure(lapply(pieces, .fun, ...), dim = dim(pieces)))
        }
    }
    else {
        pieces <- .data
    }
    n <- length(pieces)
    if (n == 0)
        return(list())
    if (.parallel && .progress != "none") {
        message("Progress disabled when using parallel plyr")
        .progress <- "none"
    }
    progress <- create_progress_bar(.progress)
    progress$init(n)
    on.exit(progress$term())
    result <- vector("list", n)
    do.ply <- function(i) {
# Save the several children pids
        savePID();
# cat(paste(Sys.info()[['nodename']], Sys.getpid(), sep='-')," running ....\n")
        piece <- pieces[[i]]
        if (.inform) {
            res <- try(.fun(piece, ...))
            if (inherits(res, "try-error")) {
                piece <- paste(utils::capture.output(print(piece)),
                  collapse = "\\n")
                stop("with piece ", i, ": \\n", piece, call. = FALSE)
            }
        }
        else {
            res <- .fun(piece, ...)
        }
        progress$step()
        res
    }
    if (.parallel) {
        i <- seq_len(n)
        fe_call <- as.call(c(list(quote(foreach::foreach), i = i),.paropts))
        fe <- eval(fe_call)
        result <- foreach::`%dopar%`(fe, do.ply(i))
    }
    else {
        result <- loop_apply(n, do.ply)
    }
    attributes(result)[c("split_type", "split_labels")] <- attributes(pieces)[c("split_type","split_labels")]
    names(result) <- names(pieces)
    if (!is.null(dim(pieces))) {
        dim(result) <- dim(pieces)
    }
    result
}
