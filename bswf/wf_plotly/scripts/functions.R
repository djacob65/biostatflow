##################################################
## R scripts for BioStatFlow
##
## Author: Daniel Jacob, daniel.jacob <at> inra.fr
## UMR 1332 BFP, INRA Villenave d'Ornon
##
## License: GNU GPL (>= 2)
###################################################

##########################################################################
## GLOBAL INIT                                                          ##
##########################################################################

options(digits=15)

gWIDTH <- 800
gHEIGHT <- 600
LS <- 1
cexlabel <- 1
IMGTYPE <- "svg"

trim<-function(x) gsub("^\\s+|\\s+$", "", x)

colors <- c("red", "cornflowerblue", "darkgreen", "blueviolet", "orange", 
             "magenta", "darkred", "coral", "mediumvioletred", "yellow4",
             "seagreen2", "lightskyblue", "darkcyan", "yellowgreen", "limegreen",
             "wheat2", "yellow4",  "violetred1", "darkorange", "cyan4")

pc1 <- 1
pc2 <- 2
pc3 <- 3
pc4 <- 4

matrix <- dataInMat[,-1]
matrix <- as.matrix(matrix)
if (dim(matrix)[2]==1) {
   colnames(matrix) <- colnames(dataInMat)[2]
}
rownames(matrix) <- trim(dataInMat[,1])

factors <- dataInFact
factors[,1] <- trim(dataInMat[,1])
colFacteur <- trim(colnames(dataInFact))
fac1 <- 2
fac2 <- 3

factors[,fac1] <- trim(factors[,fac1])
fac.v1 <- as.factor(factors[,fac1]);

NBFAC <- 2
if (length(colFacteur)<3) {
   NBFAC <- 1;
   factors <- as.matrix(cbind(factors[,c(1:2)], as.vector(rep('a',nrow(factors)))));
   colFacteur[3] <- "F2";
   colnames(factors) <- colFacteur;
   fac.v2 <- as.factor(factors[,fac2]);
}
if (length(colFacteur)>2) {
   factors[,fac2] <- trim(factors[,fac2])
   fac.v2 <- as.factor(factors[,fac2]);
}
fac.colors <- list( fac.v0=rainbow(nlevels(fac.v1)*nlevels(fac.v2), s=0.8, v=0.75),
                    fac.v1=rainbow(nlevels(fac.v1), s=0.8, v=0.75), 
                    fac.v2=rainbow(nlevels(fac.v2), s=0.8, v=0.75) 
                  )
# Erase/Replace colors by user ones if applicable
if (file.exists("../colors.dat")) {
   ColFact<- read.table("../colors.dat", dec=".", sep=";", stringsAsFactors=F, header=F, comment.char = "")
   if (length(ColFact[,1])>=nlevels(fac.v1)) {
       fac.colors$fac.v1 <- ColFact[1:nlevels(fac.v1),1]
   } else {
       fac.colors$fac.v1 <- c ( ColFact[,1], fac.colors$fac.v1[1:(nlevels(fac.v1)-length(ColFact[,1]))] )
   }
   if (NBFAC==2 && dim(ColFact)[2]>1) {
      if (length(ColFact[,2])>=nlevels(fac.v2)) {
          fac.colors$fac.v2 <- ColFact[1:nlevels(fac.v2),2]
      } else {
          fac.colors$fac.v2 <- c ( ColFact[,2], fac.colors$fac.v2[1:(nlevels(fac.v2)-length(ColFact[,2]))] )
      }
   }
}

#cat("NB Factors=",NBFAC,"\n")

NCPU <- Sys.getenv('NUMBER_OF_PROCESSORS')
#cat("NB Cores=",NCPU,"\n")

assoc1 <- 0
assoc2 <- 1
assoc3 <- 1
ellipse <- 1

options(warn = -1)
options(width=1024)
options(max.print=1000000)

suppressMessages(library(svglite))
suppressMessages(library(Cairo))
suppressMessages(library(compiler))
suppressMessages(library(ade4))
suppressMessages(library(car))
suppressMessages(library(ggplot2))
suppressMessages(library(gridExtra))
#suppressMessages(library(ggalt))
suppressMessages(library(plotly))
suppressMessages(library(plyr))

CairoFonts(
   regular="Palatino:style=Regular",
   bold="Palatino:style=Bold",
   italic="Palatino:style=Italic",
   bolditalic="Palatino:style=Bold Italic,BoldItalic",
   symbol="Symbol"
)

even <- function(N) {
   ifelse((N %% 2)==0, return(c(1:round(N/2))*2 - 1), return(c(1:round((N+1)/2))*2 - 1) )
}
odd <- function(N) {
   ifelse((N %% 2)==0, return(c(1:round(N/2))*2), return(c(1:round((N-1)/2))*2) )
}

usrname <- ''
usrname <- tryCatch({ 
              V <- scan(file="../../query/user_filename", what=list(usrname=''), sep="\n");
              V$usrname;
           }, error = function(err) {} )

savePID <- function (){
  z <- file("pid", "a"); writeLines(as.character(Sys.getpid()), z, sep="\n"); close(z)
}

saveMat <- function(mat, filename, firstlabel="Variables", quote=FALSE, sep="\t")
{
   nmat <- cbind( rownames(mat), mat)
   colnames(nmat) <- c(firstlabel, colnames(mat) )
   write.table(nmat,filename, row.names=F, col.names=T, na="", quote=quote, sep=sep)
}

handsontable <- function(filename) {
   file.copy('handsontable.tmpl',paste0(filename,'.htm'));
}

# To be compliant with R scripts using GDD, in previous version of R (< 3.0)
GDD <- function(file, type = "png", width = gWIDTH, height = gHEIGHT, pointsize=15)
{
    if (type == "svg") {
       OUTGRAPH <- sprintf("%s.%s",file,type);
       svglite(OUTGRAPH, width = 14, height = 11)
    }
    if (type == "png") {
       OUTGRAPH <- sprintf("%s.%s",file,type);
       png(OUTGRAPH,width,height, pointsize=pointsize, type="cairo-png")
    }

}

GDD.off <- function() {
    #mtext(usrname,side=4);
    #mtext(paste('(C) INRAE, BioStatFlow',format(Sys.Date(), format="%B %d %Y"),'-',usrname),side=4,line=1)
    invisible(dev.off());
}

# Extract a submatrix according to a condition applied on the rows 
# with an output matrix even if the number of rows is equal to 1
getMrow <- function(M, cond) {
  V <- M[cond, ]
  rn <- rownames(M)[cond]
  if (! 'matrix' %in% class(V))
     V <- matrix(V, nrow=1, dimnames=list(rn, names(V)))
  V
}

# Extract a submatrix according to a condition applied on the cols 
# with an output matrix even if the number of cols is equal to 1
getMcol <- function(M, cond) {
  V <- M[, cond]
  cn <- colnames(M)[cond]
  if (! 'matrix' %in% class(V))
     V <- matrix(V, ncol=1, dimnames=list(names(V), cn))
  V
}

# M <- matrix( c('A', 1, 2, 'B', 3, 4, 'C', 5, 6, 'D', 7, 8), nrow=4, byrow=TRUE, 
#              dimnames=list( c('row1', 'row2', 'row3', 'row4'), c('Name', 'C.1', 'C.2')))
#getMrow(M, which(M[,1] %in% 'C'))
#getMcol(M, 2)

get_Clusters <- function(data, MAGGLO="mean") {
    if( MAGGLO=="mean") fun <- mean;
    if( MAGGLO=="median") fun <- median;
    Clusters <- unique(sort(association[,2]))
    M <- sapply(Clusters, function(x) { 
             L <- association[which(association[,2] == x),1]                  # get buckets for cluster x
             apply( as.matrix(data[, which(colnames(data) %in% L)]), 1, fun ) # applies the mean on these bucket columns
         })
    colnames(M) <- Clusters
    M <- cbind(M, data[, !(colnames(data) %in% association[,1])])
    M
}

get_ClusterNames <- function(varnames) {
   selVars <- varnames %in% association[,1]
   sapply( 1:length(selVars), 
           function(x){ if (selVars[x]){ association[ which(association[,1]==varnames[x]), 2] } else { varnames[x] }} )
}

# Variable selection by applying an one-way anova on a factor
# X      : input matrix
# groups : vector of groups; same dimension as input matrix rows
# nbvar  : max number of variables to be selected
# ptype  : =0 for Parametric (0) or =1 for Non-parametric (Kruskal Wallis)
# tcorr  : method for adjusting p values ("holm", "hochberg", "hommel", "bonferroni", "BH", "BY", "fdr", "none")
aovSel <- function(X,groups, nbvar=50, ptype=0, tcorr='fdr')
{
   if (PTYPE==0) {
      aov.fac <- function(x) {unlist(summary(aov(x ~ groups)), use.names=F)[9]; }
   } else {
      Group <- as.factor(groups)
      aov.fac <- function(x) { as.numeric(unlist(kruskal.test(x ~ Group), use.names=F)[3]); }
   }
   aov.vec<-t(apply(X, 2, aov.fac));
   if(tcorr != "none") aov.vec <- p.adjust(aov.vec, tcorr)
   ord.inx <- order(as.numeric(aov.vec), decreasing = FALSE);
   aov.vec <- as.matrix(aov.vec[ord.inx]);
   nbcol <- min( dim(aov.vec)[1], nbvar )
   rownames(aov.vec) <- colnames(X[,ord.inx])
   metdata <- as.matrix(X[,rownames(aov.vec)[c(1:nbcol)]])
   metdata
}

# function to calculate tick mark based on Heckbert algorithm
# available in the "labeling" package implemented by Justin Talbot
#' Heckbert's labeling algorithm
#' Heckbert, P. S. (1990) Nice numbers for graph labels, Graphics Gems I, Academic Press Professional, Inc.
#' @author Justin Talbot \email{jtalbot@@stanford.edu}
heckbert <- function(dmin, dmax, m)
{
    range <- .heckbert.nicenum((dmax-dmin), FALSE)
    lstep <- .heckbert.nicenum(range/(m-1), TRUE)
    lmin <- floor(dmin/lstep)*lstep
    lmax <- ceiling(dmax/lstep)*lstep
    seq(lmin, lmax, by=lstep)
}

.heckbert.nicenum <- function(x, round)
{
    e <- floor(log10(x))
    f <- x / (10^e)
    if(round)
    {
        if(f < 1.5) nf <- 1
        else if(f < 3) nf <- 2
        else if(f < 7) nf <- 5
        else nf <- 10
    }
    else
    {
        if(f <= 1) nf <- 1
        else if(f <= 2) nf <- 2
        else if(f <= 5) nf <- 5
        else nf <- 10
    }
    nf * (10^e)
}

# test if a matrix is empty
isEmptyMatrix<-function(mat)
{
    if(is.null(mat) | length(mat)==0){
        return(TRUE);
    }

    if(nrow(mat)==0 | ncol(mat)==0){
            return(TRUE);
    }
    if(is.na(mat[1,1])){
            return(TRUE);
    }
    return(FALSE);
}

#-------------------------------------------------------------------------------------------------------------------------
# ggplot2 routines
#-------------------------------------------------------------------------------------------------------------------------

##########################################################################
## See https://github.com/hrbrmstr/ggalt/blob/master/R/geom_encircle.r
## author: Ben Bolker
##########################################################################

draw_key_hack <- function(data, params, size) {
  data$fill <- alpha(data$fill, data$alpha)
  data$alpha <- 1

  grobTree(
    if (!is.na(data$fill)) grid::rectGrob(gp = gpar(col = NA, fill = data$fill)),
    draw_key_path(data, params)
  )
}

GeomEncircle <- ggplot2::ggproto("GeomEncircle", Geom,
  required_aes = c("x", "y"),
  default_aes = aes(colour = "black",
                    fill = NA, ## ???
                    alpha = 1,
                    linetype=1,
                    size=1,
                    s_shape=0.5,  ## corresponds to default shape in xspline of -0.5
                    s_open=FALSE,
                    expand=0.05,
                    spread=0.1),
  draw_key = draw_key_hack, ## ???

  draw_group = function(data, panel_scales, coord) {
    ## browser()
    coords <- coord$transform(data, panel_scales)
    first_row <- coords[1, , drop = FALSE]
    rownames(first_row) <- NULL ## prevent warning later

    m <- lapply(coords[,c("x","y")],mean,na.rm=TRUE)
    ch <- grDevices::chull(coords[c("x","y")])

    mkcoords <- function(x,y) {
        data.frame(x,y,first_row[!names(first_row) %in% c("x","y")])
    }

    coords <- coords[ch,]
    ## FIXME: using grid:: a lot. importFrom instead?

    ## convert from lengths to physical units, for computing *directions*
    cc <- function(x,dir="x")
        grid::convertUnit(grid::unit(x,"native"),"mm",typeFrom="dimension",
                          axisFrom=dir,valueOnly=TRUE)

    ## convert back to native (e.g. native + snpc offset)
    cc_inv <- function(x,dir="x")
        grid::convertUnit(x,"native",typeFrom="location",
                          axisFrom=dir,valueOnly=TRUE)

    cc_comb <- function(x1,x2,dir="x")
        cc_inv(unit(x1,"native")+unit(x2,"snpc"),dir=dir)

    ## find normalized vector: d1 and d2 have $x, $y elements
    normFun <- function(d1,d2) {
        dx <- cc(d1$x-d2$x)
        dy <- cc(d1$y-d2$y)
        r <- sqrt(dx*dx+dy*dy)
        list(x=dx/r,y=dy/r)
    }

    if (nrow(coords)==1) {
        ## only one point: make a diamond by spreading points vertically
        ## and horizontally
        coords <- with(coords,
                       mkcoords(
                           c(x,x+spread,x,x-spread),
                           c(y+spread,y,y-spread,y)))
    } else if (nrow(coords)==2) {
        ## only two points: make a diamond by spreading points perpendicularly
        rot <- matrix(c(0,1,-1,0),2)
        dd <- c(rot %*% unlist(normFun(coords[1,],coords[2,])))*
                     coords$spread
        coords <- with(coords, {
            ## figure out rotated values, then convert *back* to native units
            ## already in scaled units, so ignore?
            x <- c(x[1],
                   m$x+dd[1], ## cc_comb(m$x,dd[1]),
                   x[2],
                   m$x-dd[1]) ## cc_comb(m$x,-dd[1]))
            y <- c(y[1],
                   m$y+dd[2], ## cc_comb(m$y,dd[2],"y"),
                   y[2],
                   m$y-dd[2]) ## cc_comb(m$y,-dd[2],"y"))
            mkcoords(x,y)
        })
    }

    disp <- normFun(coords,m)

    ## browser()

    gp <- grid::get.gpar()
    pars1 <- c("colour","linetype","alpha","fill","size")
    pars2 <- c("col","lty","alpha","fill","lwd")
    gp[pars2] <- first_row[pars1]
    grid::xsplineGrob(
        with(coords,unit(x,"npc")+disp$x*unit(expand,"snpc")),
        with(coords,unit(y,"npc")+disp$y*unit(expand,"snpc")),
        ## coords$x,
        ## coords$y,
      shape = coords$s_shape-1,  ## kluge!
      open = first_row$s_open,
      gp = gp)
  }
)

##########################################################################
## Fonction geom_encircle
##########################################################################
geom_encircle <- function(mapping = NULL, data = NULL, stat = "identity",
                         position = "identity", na.rm = FALSE, show.legend = NA,
                         inherit.aes = TRUE, ...) {
  layer(
    geom = GeomEncircle, mapping = mapping,  data = data, stat = stat,
    position = position, show.legend = show.legend, inherit.aes = inherit.aes,
    params = list(na.rm = na.rm, ...)
  )
}

##########################################################################
## Fonction geom_cluster
##########################################################################
geom_cluster <- function(g=NULL, data, level=0.8, lw=0.3, ps=0.5, fs=4, min.size=1, npoints=50, 
                         draw.contour="ellipse", draw.points=TRUE, draw.labels=TRUE, color.labels=NULL)
{
    ## Compute confidence ellipses.
    ##  x covariance matrix
    ##  level confidence level used to construct the ellipses. By default, 0.95.
    ##  npoint number of points used to draw the ellipses.
    .ellipse <- function(x, scale = c(1, 1), centre = c(0, 0), level = 0.95, which = c(1,2), npoints = 100)
    {
        names <- c("x", "y")
        if (is.matrix(x)) {
          xind <- which[1]
          yind <- which[2]
          r <- x[xind, yind]
          if (missing(scale)) {
            scale <- sqrt(c(x[xind, xind], x[yind, yind]))
            if (scale[1] > 0)
              r <- r/scale[1]
            if (scale[2] > 0)
              r <- r/scale[2]
          }
          if (!is.null(dimnames(x)[[1]]))
            names <- dimnames(x)[[1]][c(xind, yind)]
        }
        else r <- x
        t = sqrt(stats::qchisq(level, 2))
        r <- min(max(r, -1), 1)
        d <- acos(r)
        a <- seq(0, 2 * pi, len = npoints)
        matrix(c(t*scale[1]*cos(a + d/2) + centre[1], t*scale[2]*cos(a - d/2) + centre[2]), npoints, 2, dimnames = list(NULL, names))
    }
    expand_polygon <- function(X,expand=0.1,tol=1e-3)
    {
       X2 <- X
       nl <- dim(X)[1]
       for( i in 1:nl ) {
           if(i==1)        idx <- c( nl,  i+1)
           if(i==nl)       idx <- c( i-1, 1 )
           if(i<nl && i>1) idx <- c( i-1, i+1 )
           dx <- X[i,1] - 0.5*(X[ idx[1], 1] + X[ idx[2], 1])
           dy <- X[i,2] - 0.5*(X[ idx[1], 2] + X[ idx[2], 2])
           dom <- sqrt((dx)^2 + (dy)^2)
           if ( abs(dx)<tol ) { X2[i, 1:2] <- c(X[i,1], X[i,2] + sign(dy)*expand*dom);  next; }
           if ( abs(dy)<tol ) { X2[i, 1:2] <- c(X[i,1] + sign(dx)*expand*dom, X[i,2] ); next; }
           m=dy/dx; delta <- expand*dom/sqrt(m*m+1)
           X2[i, 1:2] <- c( X[i,1] + sign(dx)*delta, X[i,2] + sign(dy)*sign(m)*m*delta );
       }
       X2
    }

    clustids <- unique(data$CLID)
    clustsize <- sapply(1:length(clustids), function(x) { sum(data$CLID==clustids[x]) })
    dfsub <- data[data$CLID %in% clustids[clustsize>=min.size],]
    subCL <- sort(unique(dfsub$CLID))
    centroids <- aggregate(cbind(pc1,pc2) ~ CLID , dfsub, mean)
    centroids$color=sample(rainbow(length(subCL), s=0.85, v=0.7))
    dfsub$color <- sapply( dfsub$CLID, function(x) { centroids[centroids$CLID==x,]$color })

    for( i in 1:length(subCL) ) {
       dfcl <- dfsub[dfsub$CLID==subCL[i],]
       dfct <- centroids[centroids$CLID==subCL[i],]
       if (sum(subCL[i] %in% clustids[clustsize<=2])) {
          if (draw.contour!="none")
              g <- g + geom_path(data=dfcl, color=dfct$color, alpha = 0.2)
       } else {
          if (sum(grep("ellipse", draw.contour))>0) {
              dfel <- data.frame(CLID=subCL[i], .ellipse(cov(dfcl[, c("pc1","pc2")]), 
                                 centre=as.matrix(dfct[,c("pc1","pc2")]), level=level, npoints=npoints),stringsAsFactors=FALSE)
              if (draw.contour=="ellipse")
                 g <- g + geom_polygon(data = dfel, aes(pc1, pc2), fill=dfct$color, alpha = 0.2, show.legend=FALSE)
              if (draw.contour=="ellipse2")
                 g <- g + geom_path(data=dfel, color=dfct$color, size=lw, alpha = 0.5)
          }
          if (draw.contour=="polygon") {
              #dfel <- dfcl[chull(dfcl[, 1:2]), ]
              dfel <- expand_polygon(dfcl[chull(dfcl[, 1:2]), ], expand=0.2)
              g <- g + geom_polygon(data = dfel, aes(pc1, pc2), fill=dfct$color, alpha = 0.2)
          }
          if (draw.contour=="encircle") # library(ggalt)
              g <- g + geom_encircle(data=dfcl, aes(pc1,pc2), fill=dfct$color, expand=0.01, s_shape=0.1, spread=0.04, alpha=0.2, colour="white")
          if (draw.contour=="star") {
              n <- nrow(dfcl)
              dfel <- data.frame(X=c(rep(dfct$pc1[1],n), dfcl$pc1), Y=c(rep(dfct$pc2[1],n), dfcl$pc2))
              dfel$grp <- as.factor(rep(1:n, times = 2))
              g <- g + geom_line(data=dfel, aes(X, Y, group = grp), color=dfct$color, size=lw)
          }
       }
       if (draw.points) g <- g + geom_point(aes(pc1,pc2), data=dfcl, color=dfct$color, size=ps)
   }
   if (draw.labels) {
         thecolors <- centroids$color
         if (! is.null(color.labels)) thecolors <- color.labels
         g <- g + geom_text(aes(label=CLID), data=centroids, color=thecolors, hjust=0.5,vjust=0.5, size=fs, , fontface="bold")
   }
   g
}


##########################################################################
## Fonction ggplot.loadings                                               ##
##########################################################################
## Loadings plot : Input : data [N,PC] N variables (rows), PC (columns)
## 
## dataInMat : original data & factors : original factors
## 
## To use with associations file, one need some variables :
## assoc1=Use Associations
## assoc2=Only Labels
## assoc3=Highlight Labels
## 
## Note : the size of the ellipses is related to the level of confidence chosen p: 
## p = 1 - exp(-cellipse^2 / 2) => cellipse <- sqrt(qchisq(p, 2))
## With a confidence level at 66.66% (2/3), we have cellipse = 1.5
## See http://www.visiondummy.com/2014/04/draw-error-ellipse-representing-covariance-matrix/
##     http://www.earth-time.org/projects/upb/public_docs/ErrorEllipses.pdf
##########################################################################

ggplot.loadings <- function (data, pc1, pc2, EV=NULL, main="Loadings",  gcontour="ellipse", fsize=3)
{
   P <- data[,c(pc1,pc2)]
   Loadings <- data.frame(IDS=rownames(P), pc1=P[,1], pc2=P[,2])
   xlabs <- colnames(P)[1]; ylabs <- colnames(P)[2]
   if (! is.null(EV)) {
      xlabs <- paste0(xlabs," (",round(EV[pc1],2),"%)"); ylabs <- paste0(ylabs," (",round(EV[pc2],2),"%)")
   }

   fCLUST <- (assoc1==1)
   fONLYLABELS <- (assoc2==0)
   fHIGHLABLELS <- (assoc3==1)
   draw.points <- TRUE
   draw.labels <- TRUE
   lw <- 0.3 # linewidth
   ps <- 0.5 # pointsize
   fs <- fsize   # fontsize

   if (!fCLUST || (fCLUST && fONLYLABELS)) {
      facpc <- 0.7 # threshold value for highlighting loadings
      Loadings$change <- rep("nochange", dim(Loadings)[1])
      Loadings$change[ Loadings$pc2 > facpc*max(Loadings$pc2) ] <- paste0("UP.PC",pc2)
      Loadings$change[ Loadings$pc2 < facpc*min(Loadings$pc2) ] <- paste0("DOWN.PC",pc2)
      Loadings$change[ Loadings$pc1 > facpc*max(Loadings$pc1) ] <- paste0("UP.PC",pc1)
      Loadings$change[ Loadings$pc1 < facpc*min(Loadings$pc1) ] <- paste0("DOWN.PC",pc1)
   }

   g <- ggplot(Loadings, aes(pc1, pc2)) + ggtitle(main) +
        geom_hline(yintercept=0, color="red", linetype="dashed", , size=0.2) + 
        geom_vline(xintercept=0, color="red", linetype="dashed", , size=0.2) +
        labs(x=xlabs, y=ylabs) + theme_light()
   if (fCLUST && !fONLYLABELS)
        g <- g + theme(legend.position="none", text=element_text(size=9), panel.grid.major = element_blank(), panel.grid.minor = element_blank(),
                 plot.margin=margin(t = 0, r = 0, b = 0, l = 0, unit = "pt"))

   if (fCLUST) {
         if (fONLYLABELS) { # Merged Clusters
              L <- which( rownames(P) %in% association[,2] )
              Clusters <- data.frame( pc1 = P[L,1], pc2 = P[L,2], CLID = rownames(P)[L], change=Loadings$change[L] )
              if (fHIGHLABLELS)  {
                    g <- g + geom_text(aes(label=IDS),hjust=0.5,vjust=0.5, color="grey", size=3) +
                             geom_text(aes(pc1, pc2, label=CLID), data=Clusters, hjust=0.5,vjust=0.5, color="blue", size=3)
              } else {
                    g <- g + scale_color_manual(values = c("#26bf63", "#2663bf", "#bf2626", "#d093df", "darkgrey") ) +
                    #g <- g + scale_color_manual(values = c("darkviolet", "red", "blue", "darkgreen", "darkgrey" )) + 
                             geom_text(aes(label=IDS, color=change),hjust=0.5,vjust=0.5, size=3) +
                             geom_text(aes(pc1, pc2, label=CLID, color=change), data=Clusters, hjust=0.5,vjust=0.5, size=3)
              }
         } else { # No Merged Clusters
              L <- which( rownames(P) %in% association[,1] )
              Clusters <- data.frame( pc1 = P[L,1], pc2 = P[L,2],  
                                      CLID=sapply(rownames(P)[L], function(x) { association[which(association[,1] == x),2] }) )
              g <- g + geom_text(aes(label=IDS),hjust=0.5,vjust=0.5, color="lightgrey", size=3, check_overlap = TRUE)
              g <- geom_cluster(g,data=Clusters, level=0.8, lw=lw, ps=ps, fs=fs, 
                              draw.contour=gcontour, draw.points=draw.points, draw.labels=draw.labels)
         }
   } else {
         g <- g + scale_color_manual(values = c("darkviolet", "red", "blue", "darkgreen", "darkgrey" )) +
                  geom_text(aes(label=IDS, color=change),hjust=0.5,vjust=0.5, size=3)
   }
   g
}


##########################################################################
## Fonction ggplot.scores                                                 ##
##########################################################################
## Scores plot : Input : data [N,PC] N individus (rows), PC (columns)
## 
## dataInMat : original data & factors : original factors
## flg : 0 put colors for PC1 and letters for PC2; 1 reverse
## 
## Note : the size of the ellipses is related to the level of confidence chosen: p = 1 - exp(-cellipse^2 / 2)
## It defaults to 1.5, so ellipses by default would contain about 2/3 of the points. To get 95% CI, use 2.448. Etc.
##########################################################################
ggplot.scores <- function (data, pc1, pc2, groups=NULL, EV=NULL, main="Scores", gcolfac=1, glabels=FALSE, psize=3, gcontour="ellipse", params=list(cellipse=0.95))
{
   S <- data[,c(pc1,pc2)]
   xlabs <- colnames(S)[1]; ylabs <- colnames(S)[2]
   if (! is.null(EV)) {
      xlabs <- paste0(xlabs," (",round(EV[pc1],2),"%)"); ylabs <- paste0(ylabs," (",round(EV[pc2],2),"%)")
   }
   if (is.null(groups)) {
      Scores <- data.frame(IDS=rownames(S), pc1=S[,1], pc2=S[,2])
      g <- ggplot(Scores, aes(pc1, pc2)) + ggtitle(main) +
            geom_point() + geom_text(aes(label=IDS),hjust=0.5,vjust=0.5, size=psize) + 
            labs(x=xlabs, y=ylabs, colour = "") + theme_light() + 
            theme(legend.position="none", plot.margin=margin(t = 0, r = 0, b = 0, l = 0, unit = "pt") )
   } else {
      Scores <- data.frame(IDS=rownames(S), pc1=S[,1], pc2=S[,2], groups=groups)
      if (glabels) {
          g <- ggplot(Scores, aes(pc1, pc2, color = groups, fill = groups)) + 
               geom_point() + geom_text(label=Scores$IDS, hjust=0.5,vjust=0.5, size=psize)
      } else {
          g <- ggplot(Scores, aes(pc1, pc2, shape=groups, color = groups, fill = groups)) +
               geom_point(size=psize)
          shape_values <- c(15:17, 23,25, 18:22, 0:14, 15:17, 23,25, 18:22, 0:14, 15:17, 23,25, 18:22, 0:14)
          if (nlevels(groups)<=length(shape_values)) {
              g <- g + scale_shape_manual("",values = shape_values )
          }
      }
      gcolfac <- max(gcolfac,1)
      g <- g + scale_colour_manual(values = fac.colors[[gcolfac]]) + scale_fill_manual(values = fac.colors[[gcolfac]])
      if (gcontour=="ellipse")  g <- g + stat_ellipse(geom = "polygon", alpha = 0.2, level=params$cellipse, show.legend=FALSE)
      if (gcontour=="ellipse2") g <- g + stat_ellipse(aes(color = groups), level=params$cellipse, show.legend=FALSE)

      if (gcontour=="polygon") {
          find_hull <- function(Scores) Scores[chull(Scores[,2], Scores[,3]), ]
          hulls <- plyr::ddply(Scores, "groups", find_hull)
          g <- g + geom_polygon(data = hulls, aes(pc1, pc2, fill=factor(groups)), alpha = 0.2, show.legend=FALSE)
      }
      g <- g + labs(x=xlabs, y=ylabs, color = "") + theme_light() + ggtitle(main) + 
               theme(legend.text=element_text(size=9), plot.margin=margin(t = 0, r = 0, b = 0, l = 0, unit = "pt") )
   }
   g
}

ggplot.evnorm <- function(evnom, xlab="PC", ylab="% Variance")
{
   df<-data.frame(EV=evnom,PC=c(1:length(evnom)))
   g <- ggplot( df, aes(x=PC, y=EV) ) + geom_bar(stat="identity") + labs(x = xlab, y = ylab) +
         geom_text(aes(y=0, label=PC), size=4, vjust=1.5) +
         theme_light() + theme(panel.grid.major = element_blank(), panel.grid.minor = element_blank(), panel.border = element_rect(color="white"),
                               axis.ticks.y=element_line(color="black"),axis.text.x=element_blank(),axis.ticks.x=element_blank())
   g
}

comp.barplot <- function (M,cp,nbvar,title=NULL, ggplot=FALSE)
{
    if ((assoc1) && (dim(association)[1]>1)) {
       rownames(M)[rownames(M) %in% association[,1]] <- association[association[,1] %in% rownames(M),2]
    }
    #r <- round(abs(max(M[,cp])/min(M[,cp])),0)
    r <- 1
    pm <- nbvar*r/(1+r)
    nm <- nbvar - pm
    N <-M[order(M[,cp],decreasing = T),cp]
    Np <- length(N[N>=0])
    Nn <- length(N[N<0])
    if (Np>=pm) {
       if (Nn>=nm) { p <- pm;  n <- nm; }        else { n <- Nn; p <- nbvar - n;  }
    } else {
       if (Nn>=nm) { p <- Np;  n <- nbvar - p; } else { n <- Nn; p <- Np; }
    }
    Vp <- NULL; if (p>0) Vp <- N[1:p] 
    Vn <- NULL; if (n>0) Vn <- N[(length(N)-n+1):length(N)]
    V <- c( Vp, Vn )
    if (is.null(title)) title <- colnames(M)[cp]
    if (ggplot) {
       df <- data.frame( X=names(V), Y=V, group=order(V) )
       df$group <- factor(df$group, levels = df$group)
       g <- ggplot(df, aes(x=group, y=Y, fill=group)) + coord_flip() + labs(x = "", y = "") + ggtitle(colnames(M)[cp]) + 
            geom_bar(stat = "identity", , show.legend = FALSE) + 
            geom_text(aes(x=group, y=0, label=X), size=4,  hjust=ifelse(sign(df$Y)>0, 1.1, -0.1)) +
            theme_light() + theme(axis.text.y=element_blank(),axis.ticks.y=element_blank(), 
                                  panel.grid.major = element_blank(), panel.grid.minor = element_blank(),
                                  panel.border = element_rect(color="white"), 
                                  axis.line.x=element_line(color="black"), axis.ticks.x=element_line(color="black"))
       g
    } else {
       mp<-barplot(as.vector(V),adj=1, lwd=2, horiz=T,col=cm.colors(nbvar,alpha=0.6),axisnames=TRUE)
       Vnames <- names(V)
       if (n>0) {
           names(V)[as.vector(V)>0]<- ""
           text(as.vector(V)>0,mp,names(V),pos=2, cex=cexlabel)
       }
       if (p>0) {
          names(V) <- Vnames
          names(V)[as.vector(V)<0]<- ""
          text(as.vector(V)<0,mp,names(V),pos=4, cex=cexlabel)
       }
       title(title)
    }
}

ggsave_plotly <- function(filename, g, svg_save=TRUE, width=NULL, height=NULL, textposition = "right", xlegendShift=FALSE, addButton="newtab")
{
       # Save to SVG format
      if (svg_save) {
          if (!dir.exists('svg')) dir.create('svg')
          ggsave(file=sprintf("svg/%s",sub("html$",'svg',filename)), plot=g, width=10, height=8)
      }
      gg <- ggplotly(g, width = width, height = height) %>% style(textposition = textposition)

      if (addButton == "newtab") {
          button <- list(
              name = "Open in a New Tab",
              icon = list(
                  width = 1792, height = 1792,
                  path = 'M893 0q240-2 451 120 232 134 352 372l-742-39q-160-9-294 74.5t-185 229.5l-276-424q128-159 311-245.5t383-87.5zm-747 405l337 663q72 143 211 217t293 45l-230 451q-212-33-385-157.5t-272.5-316-99.5-411.5q0-267 146-491zm1586 169q58 150 59.5 310.5t-48.5 306-153 272-246 209.5q-230 133-498 119l405-623q88-131 82.5-290.5t-106.5-277.5zm-836 20q125 0 213.5 88.5t88.5 213.5-88.5 213.5-213.5 88.5-213.5-88.5-88.5-213.5 88.5-213.5 213.5-88.5z'
              ),
              click = htmlwidgets::JS(
                  sprintf(
                      "function(gd) {
                          window.open(%s, '_blank');
                      }",
                      as.character(jsonlite::toJSON(filename, auto_unbox = TRUE))
                  )
              )
          )
          gg <- gg %>%  config(modeBarButtonsToAdd = list(button))
      }
      if (addButton == "help") {
          button <- list(
              name = "Help on Buttons",
              click = htmlwidgets::JS(
                  "function(gd) {window.open('https://help.plot.ly/getting-to-know-the-plotly-modebar/','_blank');}"
              )
          )
          gg <- gg %>% config(modeBarButtonsToAdd = list(button))
      }
      if( addButton=="none" ) {
          gg <- gg %>% config(modeBarButtonsToAdd = NULL)
      }
      gg$x$layout$margin$t <- gg$x$layout$margin$t + 50
      if (xlegendShift) gg$x$layout$annotations[[1]]$y <- gg$x$layout$annotations[[1]]$y - 0.01

      ww <- as_widget(gg)
      ww$sizingPolicy$padding <- 10
      ww$sizingPolicy$viewer$padding <- 10
      ww$sizingPolicy$browser.padding <- 10
      htmlwidgets::saveWidget(ww, file = filename)
}

ggsave_plotly_panel <- function(PANEL, g1, g2, border=1, strsize="50%,50%")
{
   # Save to SVG format
   if (!dir.exists('svg')) dir.create('svg')
   ggsave(file=sprintf("svg/%s.svg",PANEL), plot=grid.arrange(g1, g2, nrow = 1), width=20, height=10)

   f1 <- tempfile()
   f1 <- paste0(basename(f1),'.htm')
   ggsave_plotly(f1,g1,svg_save=FALSE)
   
   f2 <- tempfile()
   f2 <- paste0(basename(f2),'.htm')
   ggsave_plotly(f2,g2,svg_save=FALSE)

   stime <- as.numeric(Sys.time())
   z <- file(paste0(PANEL, ".html"), "a")
   writeLines(paste0('<FRAMESET frameborder="',border,'" COLS="',strsize,'"><FRAME marginwidth="0" marginheight="0" SRC="',f1,'?',stime,'" NAME="gauche"><FRAME marginwidth="0" marginheight="0" SRC="',f2,'?',stime,'" NAME="droite"></FRAMESET>'), z, sep="\n"); close(z)
}
