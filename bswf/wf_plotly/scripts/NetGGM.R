## NetGGM.R ##
if (LAUNCH==0) {
   print("NO NetGGM");
   quit();
}
#######################################################################################
## NetGGM                                                                          ##
#######################################################################################
## Aim: Applies a variational Bayes inference method to infer regulatory networks
##
##
## Dependency: NetDiff, igraph, networkD3
## Version 1.0 - Dec 2018 - CC Daniel Jacob
########################################################################################

CHARGE <- 300*(gravity-1)-30
FDR <- 1
PNGLIMIT_EDGES <- 500
IMGTYPE <- "png"
MAXV <- 10
xmlOut <- 0
#assocol <- 0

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
    assocol <- 0
}
cat("OK\n")

NetDiffSingle <- function (X, grp_level, qval, OUTNAME=NULL, idx=0)
{
    savePID()

    Varnames <- colnames(X)
    if (assoc1==1 && assocm==0) {
       if (sum(which(Varnames %in% association[,1]))>0) {
          g1 <- Varnames[Varnames %in% association[,1]]
          Varnames[Varnames %in% g1] <- sapply(g1, function(x) paste0(association[association[,1]==x,2],'_',x))
          association[,1] <- sapply(1:dim(association)[1], function(x) paste0(association[x,2],'_',association[x,1]))
       }
    }
    colnames(X) <- Varnames

    if (AVANCED==1) {
       net <- NetDiff::netDiffSingle(X, parallel = TRUE, 
                               param.alpha=pALPHA,param.gamma=pGAMMA,param.s=pSIGMA,param.t=pTAU,steps=pSTEPS)
    } else {
       net <- NetDiff::netDiffSingle(X, parallel = TRUE)
    }
     
    # Upper correlation matrix
    cor_mat <- net$pcor
    cor_mat[ lower.tri(cor_mat, diag=TRUE) ]<- 0
    cor_mat_all <- cor_mat

    # Threshold applied on p-values
    P <- net$lfdr
    P[ P == 0 ] <- 1e-99 # patch for the p-values that are equal to zero
    P[ P > qval ] <- 0
    P[ is.na(P) ] <- 0

    strGrp <- "Group level "
    if (idx>0) strGrp <- paste0(strGrp,idx)

    netData <- NULL
    CCNodes <- NULL
    vertice_colors <- NULL

    CRIT <- sum(P)
    if (CRIT==0) {
        cat(strGrp, grp_level, "\n")
        cat("-- No significant correlations with the chosen p-value. Try to increase p.value and/or rerun without adjusting p.values");
    } else {
    
        # Put to zero correlations corresponding to p-values greater than the threshold
        cor_mat[ P==0 ] <- 0

        # Generate the full correlation graph 
        graph <- graph.adjacency(cor_mat!=0, weighted=TRUE, mode="upper")
        
        # Save this full graph in a GraphML file format (for exporting in Cytoscape)
        if (! is.null(OUTNAME)) {
           OUTGRAPH <- paste0(OUTNAME,'.xml');
           write.graph(graph, OUTGRAPH, format="graphml")
        }

        Corr       <- t(cor_mat)[t(cor_mat)!=0]
        Pval       <- t(P)[t(cor_mat)!=0]
        GroupLevel <- rep(grp_level,length(Corr))
        Source     <- as_edgelist(graph)[,1]
        Target     <- as_edgelist(graph)[,2]

        if (FILTERVARS=='selvar' && nchar(PARVAL)>0) {
           M <- NULL
           for( i in 1:length(Source) )
              if (Source[i]==PARVAL || Target[i]==PARVAL)
                 M <- rbind(M, c(Source[i], Target[i], Corr[i], Pval[i]))
           if (LEVVAR==2) {
              L2 <- na.omit(gsub(paste0("^",PARVAL,"$"), NA, unique(sort(c(M[,1],M[,2])))))
              for( i in 1:length(Source) )
                 if (Source[i] %in% L2 || Target[i] %in% L2) 
                    M <- rbind(M, c(Source[i], Target[i], Corr[i], Pval[i]))
           }
           netData <- data.frame( Source=M[,1], Target=M[,2], Corr=as.numeric(M[,3]), Pval=as.numeric(M[,4]),
                                  GroupLevel=rep(grp_level,nrow(M)), stringsAsFactors=FALSE )
        } else {
           netData <- data.frame( Source=Source, Target=Target, Corr=Corr, Pval=Pval,
                                  GroupLevel=rep(grp_level,length(Corr)), stringsAsFactors=FALSE)
        }

        # Cross-Connectivity of Nodes
        L <- simplify2array(lapply( adjacent_vertices(graph, c(1:length(V(graph))) ), length ))
        if (FILTERVARS=='selvar' && nchar(PARVAL)>0)
            L <- L[names(L) %in% unique(sort(c(netData$Source,netData$Target)))]
        L <- L[order(L, decreasing=T)]
        L <- L[1:min(MAXV, length(L) )]
        CCNodes <- data.frame(Level=rep(grp_level, length(L)), Variables=names(L), Connection=as.numeric(L))

        # Vertice Colors
        if (assoc1==1 && assocm==0 && assocol==1) {
           Vertices <- unique(sort(as.vector(c(netData$Source,netData$Target))))
           vertice_colors <- rep('#1f77b4',length(Vertices))
           groups <- unique(sort(as.vector(association[,2])))
           groupscolors <- rainbow(length(groups), s=0.8, v=0.75)
           for( i in 1:length(Vertices) ) {
                if( sum(which(Vertices[i] %in% association[,1]))>0 ) {
                    cluster <- association[association[,1]==Vertices[i],2]
                    idcol <- which(groups %in% cluster)
                    vertice_colors[i] <- groupscolors[(idcol %% length(groupscolors))+1]
                }
           }
        }

        cat(strGrp, grp_level,": NetGGM OK\n")
    }

    list( netData=netData, CCNodes=CCNodes, vertice_colors=vertice_colors )
}

netPlot <- function(netData, vertice_colors, facname, grp_level, qval, OUTFILE)
{
   if (dim(netData)[1] < PNGLIMIT_EDGES) {
      if (assocol==1) {
         link_colors <- rep('darkgrey', dim(netData)[1]); link_colors[which(netData$Corr<0)] <- 'black'
         level1 <- paste0("<font color=\"#A9A9A9\">Positive<\\/font>")
         level2 <- paste0("<font color=\"black\">Negative<\\/font>")
      } else {
         link_colors <- rep('red', dim(netData)[1]); link_colors[which(netData$Corr<0)] <- 'green'
         level1 <- paste0("<font color=\"red\">Positive<\\/font>")
         level2 <- paste0("<font color=\"green\">Negative<\\/font>")
      }
      legendGraph <- paste0("GGM Network<br>")
      if (FILTERVARS=='selvar' && nchar(PARVAL)>0)
         legendGraph <- paste0(legendGraph,"Variable: ",PARVAL,"- Level=",LEVVAR,"<br>")
      legendGraph <- paste0(legendGraph, facname," - ",grp_level,": ", level1," vs ",level2,"<br>q-value=",qval)
      net_plot(netData, vertice_colors=vertice_colors, link_colors=link_colors, legendGraph=legendGraph, OUTFILE=OUTFILE)
   } else {
      cat("Warning:",grp_level, ": the graph plotting was not done due to the excessive size of links ( >",PNGLIMIT_EDGES,")\n")
   }
}

main_launch<-function(input_data,colfac,qval)
{
    savePID()
    groups <- factors[,colfac]
    grp_levels<- levels(as.factor(groups))
    nbgrp <- length(grp_levels)
    if (FILTERVARS=='anova') input_data <- aovSel(input_data, groups, nbvar=NMAX, ptype=PTYPE, tcorr=TCORR)
    comb <- function(x, ...) {  mapply(rbind,x,...,SIMPLIFY=FALSE); }
    net <- foreach(i=1:nbgrp, .combine=comb, .multicombine=TRUE, .errorhandling = 'remove') %dopar% {
       sub_groups<-groups[which(groups %in% grp_levels[i])]
       X <- input_data[factors[,colfac] %in% sub_groups,]
       OUTNAME <- NULL
       if (xmlOut==1) OUTNAME <- sprintf("F%d_GraphML_%d",colfac-1,i);
       out <- NetDiffSingle(X, grp_levels[i], qval, OUTNAME, idx=i)
       OUTFILE <- sprintf("F%d_NET_Graph_%d.html",colfac-1,i);
       if (!is.null(out$netData)) netPlot(out$netData, out$vertice_colors, colnames(factors)[colfac], grp_levels[i], qval, OUTFILE)
       list( netData=out$netData, CCNodes=out$CCNodes)
    }
    if (!is.null(net$netData)) {
       OUTFILE <- sprintf("F%d_NET_Graph_Edges.txt",colfac-1)
       write.table(net$netData, OUTFILE, row.names=F, col.names=T, na="", quote=F, sep="\t")
       handsontable(OUTFILE)
    }
    if (!is.null(net$CCNode)) {    
       OUTFILE <- sprintf("F%d_NET_Connect.txt",colfac-1)
       write.table(net$CCNodes, OUTFILE, row.names=F, col.names=T, na="", quote=F, sep="\t")
       handsontable(OUTFILE)
    }

}

#registerDoParallel(cores=round(sqrt(NCPU)))
registerDoParallel(cores=2)

if (TSET=="alllevels") {

    savePID()
    OUTNAME <- NULL
    if (xmlOut==1) OUTNAME <- "GraphML";
    MAXV <- 25
    if ( (FILTERVARS=='anova') && (length(levels(fac.v2))>1 || length(levels(fac.v1))>1) ) {
       if (is.null(colnames(factors)) || NBFAC==1) TFAC2 <- 1
       X <- aovSel(X, factors[,TFAC2+1], nbvar=NMAX, ptype=PTYPE, tcorr=TCORR)
    }
    net <- NetDiffSingle(X, "All levels", QVAL, OUTNAME)
    if (!is.null(net$netData)) {
       netPlot(net$netData, net$vertice_colors, "", "All levels", QVAL, "NET_Graph.html")
       OUTFILE <- "NET_Graph_Edges.txt"
       write.table(net$netData, OUTFILE, row.names=F, col.names=T, na="", quote=F, sep="\t")
       handsontable(OUTFILE)
       OUTFILE <- "NET_Connect.txt"
       write.table(net$CCNodes, OUTFILE, row.names=F, col.names=T, na="", quote=F, sep="\t")
       handsontable(OUTFILE)
    }

} else {

  # Depending on Factor selection
  if ( length(levels(fac.v2))>1 || length(levels(fac.v1))>1 ) {
     if (is.null(colnames(factors)))
        TFAC=1
     
     if (TFAC==1 || NBFAC==1)
         main_launch(X, colfac=fac1, qval=QVAL)
     
      if (TFAC==2 && NBFAC==2)
         main_launch(X, colfac=fac2, qval=QVAL)
     
     if (TFAC==0 && NBFAC==2) {
         colfac <- c(fac1, fac2)
         pit <- foreach(i=1:2) %dopar% { main_launch(X, colfac=colfac[i], qval=QVAL); }
     }
  
  }

}
