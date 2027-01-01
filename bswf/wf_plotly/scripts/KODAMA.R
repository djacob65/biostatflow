## KODAMA.R ##
if (LAUNCH==0) {
   print("NO KODAMA");
   quit();
}
#######################################################################################
## KODAMA                                                                            ##
#######################################################################################
## Aim: an R package for knowledge discovery and data mining
## a learning algorithm for unsupervised  feature extraction, specifically designed 
## for analysing noisy and high-dimensional data sets
##
## Dependency: 
## Version 1.0 - Dec 2018 - CC Daniel Jacob INRA
#######################################################################################

nbcores <- 2
FUN <- "PLS-DA"
VRMETH <- "kruskal.test"

#-----------------------------------------------
 suppressMessages(library(foreach))
 suppressMessages(library(doParallel))
 suppressMessages(library(KODAMA))
#-----------------------------------------------

repet <- dataInMat[,1]
X<-as.matrix(dataInMat[,-1])

if (assoc0==1 && dim(association)[1]>1) assoc1 <- 1

if (assoc1==1 && dim(association)[1]>1) {
    assoc2 <- 1
    if (assocm) {
        cat('Merge Variables in the same Cluster ...')
        X <- get_Clusters(X, MAGGLO)
        assoc2 <- 0
    }
}
cat("OK\n")


main_launch<-function(input_data, colfac)
{
    savePID()
    groups <- factors[,colfac]
    grp_levels<- levels(as.factor(groups))
    nbgrp <- length(grp_levels)
    facname <- colnames(factors)[colfac]
    cat(facname,":",nbgrp,"levels\n")

    if (fncomp) {
       nbcomp <- uncomp
    } else {
       sink(stderr(), type="output")
       pls <- pls.double.cv(X, as.factor(groups), perm.test=FALSE, optim=TRUE, times=100, runn=10)
       sink()
       nbcomp <- pls$bcomp
    }
    cat(facname,":", nbcomp,"components\n")

    set.seed(123)
    label <- paste0("KODAMA-",FUN)
    sink(stderr(), type="output")
    if (FCONS) {
        label <- paste0(label," with Constrain")
        kodama_out =KODAMA(input_data, M=NBITER, Tcycle=TCYLCLE, FUN=FUN, f.par=nbcomp, constrain=groups)
    } else {
        label <- paste0(label," without Constrain")
        kodama_out =KODAMA(input_data, M=NBITER, Tcycle=TCYLCLE, FUN=FUN, f.par=nbcomp)
    }
    sink()

    # Scores
    S <- kodama_out$pp
    # Loadings
    P <- t(X)%*%S

    label <- paste0(label," - ",facname)
    sink(stderr(), type="output"); pval <- k.test(S,as.factor(groups)); sink()
    cat(facname,": Entropy =",kodama_out$entropy,", p-value =",pval,"\n")

    colnames(S) <- lapply(c(1:2), function(x) paste("KC",x))
    rownames(S) <- factors[,1]
    evnorm <- simplify2array(lapply(1:2, function(i) { 100*sum(cor(S[,i],X)^2)/dim(X)[2] } ))
    names(evnorm) <- colnames(S)

    M <- cbind( factors[, c(1,colfac)], S )
    colnames(M) <- c( "Samplenames", facname, colnames(S) )
    OUTFILE <- sprintf("F%s_KODAMA_score.txt",colfac-1)
    write.table(S, OUTFILE, row.names=F, col.names=T, na="", quote=F, sep="\t")
    handsontable(OUTFILE)

    rownames(P) <- colnames(X)
    colnames(P) <- colnames(S)
    OUTFILE <- sprintf("F%s_KODAMA_loadings.txt",colfac-1)
    write.table(P, OUTFILE, row.names=F, col.names=T, na="", quote=F, sep="\t")
    handsontable(OUTFILE)

    OUTIMG <- sprintf("F%s_KODAMA_PLS",colfac-1)
    g1 <- ggplot.scores(S,1,2, groups=as.factor(groups), EV=evnorm, main=label, 
                        gcolfac=colfac, glabels=glabels, psize=psize, gcontour=gcontour, params=list(cellipse=cellipse) )
    g2 <- ggplot.loadings(P,1,2, EV=evnorm, main="Loadings Plot", gcontour=clcontour, fsize=fsize)
    ggsave_plotly_panel(OUTIMG, g1, g2)

    cat(facname,": compute ",VRMETH,"...\n")

    par(fig=c(0, 1, 0, 1))
    par(ps=2*LS)
    par(cex=1)
    cexlabel=1.2*(LS-1)/5.0+0.8

    # BarPlot of the Ranked Variables 
    L <- loads(kodama_out,method=VRMETH)
    names(L) <- colnames(input_data)
    L <- L[order(L, decreasing=T)]
    MAXV <- min(25, length(L) )

    OUTIMG <- sprintf("F%s_KODAMA_Rank",colfac-1)
    GDD(file = OUTIMG, type = IMGTYPE, width = gWIDTH, height = gHEIGHT)
       par(las=1,mar=c(5,10,4,2),ps=12)
       barplot(rev(L[1:MAXV]), names.arg=rev(names(L)[1:MAXV]), horiz=TRUE, 
               main="Ranked Variables",  xlab=VRMETH, ylab="", col=rainbow(MAXV, s=0.8, v=0.75), las=2)
    GDD.off()
    VRank <- data.frame(Factor=rep(facname, length(L)), Variables=names(L), Criterion=as.numeric(L))
    if (VRMETH=="kruskal.test") VRank$p.value=exp(-as.numeric(L))
    names(VRank)[names(VRank) == "Criterion"] <- VRMETH
    VRank
}

cat("KODAMA -",FUN,"-"); 
if (FCONS) cat(" with constrain - ") else cat(" without constrain - ")
if (fncomp) cat(uncomp,"components\n") else cat("Nb comp cutoff=auto\n");

# Depending on Factor selection
if ( length(levels(fac.v2))>1 || length(levels(fac.v1))>1 ) {
   colnames(factors) <- colFacteur
   if (is.null(colnames(factors)))
      TFAC=1
   
   if (TFAC==1 || NBFAC==1)
       VRank <- main_launch(X, colfac=fac1)
   
   if (TFAC==2 && NBFAC==2)
       VRank <- main_launch(X, colfac=fac2)
   
   if (TFAC==0 && NBFAC==2) {
       registerDoParallel(cores=nbcores)
       colfac <- c(fac1, fac2)
       VRank <- foreach(i=1:nbcores, .combine=rbind) %dopar% { main_launch(X, colfac=colfac[i]); }
   }
   if (!is.null(VRank)) {
       OUTFILE <- "VariableRanking.txt"
       write.table(VRank, OUTFILE, row.names=F, col.names=T, na="", quote=F, sep="\t")
       handsontable(OUTFILE)
    }

}
