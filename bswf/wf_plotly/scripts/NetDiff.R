## NetDiff.R ##
if (LAUNCH==0) {
   print("NO NetDiff");
   quit();
}
#######################################################################################
## NetDiff                                                                          ##
#######################################################################################
## Aim: Applies a variational Bayes inference method to infer regulatory networks
##
##
## Dependency: NetDiff, igraph, networkD3
## Version 1.0 - Dec 2018 - CC Daniel Jacob
########################################################################################

# Bayes.factor = 2, param.alpha = 1, param.gamma = 25, param.s = 20, param.t = 2.5,  steps = 100
# param.s  between 2 and 50
CHARGE <- 300*(gravity-1)-30
xmlOut <- 0

#-----------------------------------------------
 suppressMessages(library(foreach))
 suppressMessages(library(doParallel))
 suppressMessages(library(NetDiff))
#-----------------------------------------------

set.seed(123)

repet <- dataInMat[,1]
X<-as.matrix(dataInMat[,-1])

if (assoc0==1 && dim(association)[1]>1) assoc1 <- 1

if (assoc1==1 && assocm==1) {
    cat('Merge Variables in the same Cluster ...')
    X <- get_Clusters(X, MAGGLO)
}

NetDiffComp <- function (X, groups, grp_levels, qval, indx=0, OUTNAME=NULL)
{
    savePID()
    Varnames <- colnames(X)
    if (assoc1==1 && assocm==0) {
       if (sum(which(Varnames %in% association[,1]))>0) {
          g1 <- Varnames[Varnames %in% association[,1]]
          Varnames[Varnames %in% g1] <- sapply(g1, function(x) paste0(association[association[,1]==x,2],'_',x))
       }
    }
    colnames(X) <- Varnames

    if (AVANCED==1) {
       net <- NetDiff::netDiff(X, groups, Bayes.factor=pBAYESFAC, parallel = TRUE, 
                               param.alpha=pALPHA,param.gamma=pGAMMA,param.s=pSIGMA,param.t=pTAU,steps=pSTEPS)
    } else {
       net <- NetDiff::netDiff(X, groups, parallel = TRUE)
    }
    g<-NetDiff::netDiffiGraph(net, cutoff=qval)

    # Save this full graph in a GraphML file format (for exporting in Cytoscape)
    if (! is.null(OUTNAME)) {
       OUTGRAPH <- paste0(OUTNAME,'.xml');
       write.graph(graph, OUTGRAPH, format="graphml")
    }

    L <- cbind(as_edgelist(g)[,1], as_edgelist(g)[,2])

    netData <- data.frame(Source=L[,1], Target=L[,2], 
                          Corr=simplify2array(lapply( 1:dim(L)[1], function(x) { net$pcor[[1]][L[x,1],L[x,2]] } )),
                          Pval=simplify2array(lapply( 1:dim(L)[1], function(x) { net$lfdr[[1]][L[x,1],L[x,2]] } )),
                          Level1=rep( grp_levels[1], dim(L)[1] ), Level2=rep( grp_levels[2], dim(L)[1] ),
                          Type=rep(0,dim(L)[1]), Color=rep('grey',dim(L)[1]), stringsAsFactors=FALSE)

    Vertices <- unique(sort(c( unique(sort(as.vector(L[,1]))),  unique(sort(as.vector(L[,2]))) )))
    selVars <- NULL
    vertice_colors <- NULL

    if (sum(net$diff==TRUE)>0) {

       vertice_colors <- rep('#1f77b4',length(Vertices))
       selnode_color <- '#801a41fa' # '#f30843'

       Bf <- net$Bf[net$diff==TRUE]
       selVars <- data.frame(Index=rep( indx, length(Bf) ),
                             Level1=rep( grp_levels[1], length(Bf) ), Level2=rep( grp_levels[2], length(Bf) ), 
                             Variables=names(Bf), Bf=as.vector(Bf), stringsAsFactors=FALSE)
       selvars <- names(net$diff[net$diff==TRUE])

       if (indx>0) cat("Graph",indx,":")
       cat("Group levels =", grp_levels," --  VARS =",selvars,"\n")

       for (i in 1:length(selvars)) {
          selvar <- selvars[i]

          # Only in Level 1
          V1 <- c()
          if ( selvar %in% colnames(net$lfdr[[1]]) ) {
             V1 <- net$lfdr[[1]][,selvar]
             V1 <- V1[ V1 < qval ]
          }

          # Only in Level 2
          V2 <- c()
          if ( selvar %in% colnames(net$lfdr[[2]]) ) {
             V2 <- net$lfdr[[2]][,selvar]
             V2 <- V2[ V2 < qval ]
          }
       
          # Only in Level 1
          if (sum(!(names(V1) %in% names(V2)))) {
              V1p <- V1[ !(names(V1) %in% names(V2)) ]
              P1 <- net$pcor[[1]][names(V1p),selvar]
              names(P1) <- names(V1p)
              if ( dim(netData[netData$Source==selvar, ])[1]>0 ) {
                 r1 <- as.integer(rownames(netData[netData$Source==selvar, ]))
                 r1 <- r1[netData[r1, ]$Target %in% names(V1p)]
                 if (length(r1)>0) {
                    netData[r1, ]$Pval <- as.numeric(V1p[as.vector(netData[r1,]$Target)])
                    netData[r1, ]$Corr <- as.numeric(P1[as.vector(netData[r1,]$Target)])
                    netData[r1, ]$Type <- 1
                    netData[r1, ]$Color <- 'blue'
                    vertice_colors[Vertices==selvar] <- selnode_color
                 }
              }
              if ( dim(netData[netData$Source%in% names(V1p), ])[1]>0 ) {
                 r2 <- as.numeric(rownames(netData[ netData$Source %in% names(V1p), ]))
                 r2 <- r2[netData[r2, ]$Target==selvar]
                 if (length(r2)>0) {
                    netData[r2, ]$Pval <- as.numeric(V1p[as.vector(netData[r2,]$Source)])
                    netData[r2, ]$Corr <- as.numeric(P1[as.vector(netData[r2,]$Source)])
                    netData[r2, ]$Type <- 1
                    netData[r2, ]$Color <- 'blue'
                    vertice_colors[Vertices==selvar] <- selnode_color
                 }
              }
          }
          
          # Only in Level 2
          if (sum(!(names(V2) %in% names(V1)))) { 
              V2p <- V2[ !(names(V2) %in% names(V1)) ]
              P2 <- net$pcor[[2]][names(V2p),selvar]
              names(P2) <- names(V2p)
              if ( dim(netData[netData$Source==selvar, ])[1]>0 ) {
                 r1 <- as.integer(rownames(netData[netData$Source==selvar, ]))
                 r1 <- r1[netData[r1, ]$Target %in% names(V2p)]
                 if (length(r1)>0) {
                    netData[r1, ]$Pval <- as.numeric(V2p[as.vector(netData[r1,]$Target)])
                    netData[r1, ]$Corr <- as.numeric(P2[as.vector(netData[r1,]$Target)])
                    netData[r1, ]$Type <- -1
                    netData[r1, ]$Color <- 'red'
                    vertice_colors[Vertices==selvar] <- selnode_color
                 }
              }
              if ( dim(netData[netData$Source%in% names(V2p), ])[1]>0 ) {
                 r2 <- as.numeric(rownames(netData[ netData$Source %in% names(V2p), ]))
                 r2 <- r2[netData[r2, ]$Target==selvar]
                 if (length(r2)>0) {
                    netData[r2, ]$Pval <- as.numeric(V2p[as.vector(netData[r2,]$Source)])
                    netData[r2, ]$Corr <- as.numeric(P2[as.vector(netData[r2,]$Source)])
                    netData[r2, ]$Type <- -1
                    netData[r2, ]$Color <- 'red'
                    vertice_colors[Vertices==selvar] <- selnode_color
                 }
              }
          }
       }
    }
    list( netData=netData, selVars=selVars, vertice_colors=vertice_colors)
}

netPlot <- function(netData, vertice_colors, facname, grp_levels, qval, OUTFILE)
{
   if (dim(netData)[1] < PNGLIMIT_EDGES) {
      link_colors <- netData$Color
      level1 <- paste0("<font color=\"blue\">",grp_levels[1],"<\\/font>")
      level2 <- paste0("<font color=\"red\">",grp_levels[2],"<\\/font>")
      legendGraph <- paste0("GGM Network Differences<br>",facname,": ",level1," vs ",level2,"<br>q-value=",qval)
      net_plot(netData, vertice_colors=vertice_colors, link_colors=netData$Color, legendGraph=legendGraph, OUTFILE=OUTFILE)
   } else {
      cat("Warning:",grp_levels[1],"vs", grp_levels[2], ": the graph plotting was not done due to the excessive size of links ( >",PNGLIMIT_EDGES,")\n")
   }
}

main_launch<-function(input_data,colfac,gr_ref,qval)
{
    savePID()
    groups <- factors[,colfac]
    grp_levels<- levels(as.factor(groups))
    nbgrp <- length(grp_levels)
    flg_ref <- 0
    if (MODE==2 && nchar(gr_ref) && sum(grp_levels %in% gr_ref)) {
         grp_levels <- c(grp_levels[grp_levels %in% gr_ref],grp_levels[!(grp_levels %in% gr_ref)])
         flg_ref <- 1
    }

    if (nbgrp==2) {
      # Only two levels
        if (varsel==1) X <- aovSel(X,groups, nbvar=NMAX, ptype=PTYPE, tcorr=TCORR)
        OUTNAME <- NULL
        if (xmlOut==1) OUTNAME <- sprintf("F%d_GraphML",colfac-1);
        net <- NetDiffComp(X, groups, grp_levels, qval, 0, OUTNAME)
        OUTFILE <- sprintf("F%d_NET_Graph.html",colfac-1);
        netPlot(net$netData, net$vertice_colors, colnames(factors)[colfac], grp_levels, qval, OUTFILE)
    } else {
        if (MODE!=1) nbgrp <- nbgrp-1
      # Many levels
        comb <- function(x, ...) {  mapply(rbind,x,...,SIMPLIFY=FALSE); }
        net <- foreach(i=1:nbgrp, .combine=comb, .multicombine=TRUE) %dopar% {
           if (MODE==0) {
               sub_group_levels<-c(grp_levels[i], grp_levels[i+1])
               sub_groups<-groups[which(groups %in% sub_group_levels)]
               X <- input_data[factors[,colfac] %in% sub_groups,]
               if (varsel==1) X <- aovSel(X,sub_groups, nbvar=NMAX, ptype=PTYPE, tcorr=TCORR)
           }
           if (MODE==1) {
               sub_group_levels<-c(grp_levels[i], "others")
               sub_groups <- groups
               sub_groups[! groups %in% grp_levels[i]] <- "others"
               X <- input_data
               if (varsel==1) X <- aovSel(X,groups, nbvar=NMAX, ptype=PTYPE, tcorr=TCORR)
           }
           if (MODE==2 && flg_ref) {
               sub_group_levels<-c(grp_levels[1], grp_levels[i+1])
               sub_groups<-groups[which(groups %in% sub_group_levels)]
               X <- input_data[factors[,colfac] %in% sub_groups,]
               if (varsel==1) X <- aovSel(X,sub_groups, nbvar=NMAX, ptype=PTYPE, tcorr=TCORR)
           }
           OUTNAME <- NULL
           if (xmlOut==1) OUTNAME <- sprintf("F%d_GraphML_%d",colfac-1,i);
           out <- NetDiffComp(X, sub_groups, sub_group_levels, qval, i, OUTNAME)
           OUTFILE <- sprintf("F%d_NET_Graph_%d.html",colfac-1,i);
           if (!is.null(out$netData)) netPlot(out$netData, out$vertice_colors, colnames(factors)[colfac], sub_group_levels, qval, OUTFILE)
           list( netData=out$netData, selVars=out$selVars)
        }
    }
    if (!is.null(net$netData)) {
       OUTFILE <- sprintf("F%d_NET_Graph_Edges.txt",colfac-1)
       write.table(net$netData, OUTFILE, row.names=F, col.names=T, na="", quote=F, sep="\t")
       handsontable(OUTFILE)
    }
    if (!is.null(net$selVars)) {    
       OUTFILE <- sprintf("F%d_NET_selVars.txt",colfac-1)
       write.table(net$selVars, OUTFILE, row.names=F, col.names=T, na="", quote=F, sep="\t")
       handsontable(OUTFILE)
    }

}

registerDoParallel(cores=NCPU)

# Depending on Factor selection
if ( length(levels(fac.v2))>1 || length(levels(fac.v1))>1 ) {
   if (is.null(colnames(factors)))
      TFAC=1
   
   if (TFAC==1 || NBFAC==1)
       main_launch(X, colfac=fac1, gr_ref=FAC1REF, qval=QVAL)
   
      if (TFAC==2 && NBFAC==2)
       main_launch(X, colfac=fac2, gr_ref=FAC2REF, qval=QVAL)
   
   if (TFAC==0 && NBFAC==2) {
       colfac <- c(fac1, fac2)
       facref <- c(FAC1REF, FAC2REF)
       pit <- foreach(i=1:2) %dopar% { main_launch(X, colfac=colfac[i], gr_ref=facref[i], qval=QVAL); }
   }

}

