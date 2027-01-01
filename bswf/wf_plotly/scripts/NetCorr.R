## CorrNet.R ##
if (LAUNCH==0) {
   print("NO CorrNet");
   quit();
}
#######################################################################################
## CorrNet                                                                          ##
#######################################################################################
## Aim: Draw graphic correlation networks by level
##
##
## Dependency: Hmisc, igraph, networkD3
## Version 1.0 - Dec 2018 - CC Daniel Jacob
########################################################################################

CHARGE <- 300*(gravity-1)-30
FDR <- 1
PNGLIMIT_EDGES <- 500
IMGTYPE <- "png"
MAXV <- 15
xmlOut <- 0
#assocol <- 0

set.seed(123)

#-----------------------------------------------
 suppressMessages(library(foreach))
 suppressMessages(library(doParallel))
#-----------------------------------------------

repet <- dataInMat[,1]
X<-as.matrix(dataInMat[,-1])

if (assoc0==1 && dim(association)[1]>1) assoc1 <- 1

if (assoc1==1 && assocm==1) {
    cat('Merge Variables in the same Cluster ...')
    X <- get_Clusters(X, MAGGLO)
    assocol <- 0
}
cat("OK\n")

mypcor <- function (x, method = c("pearson", "spearman", "kendall"), partial=0)
{
    method <- match.arg(method)
    n <- dim(x)[1]
    p <- dim(x)[2]
    gp <- p - 2

    repeat {
       if (partial>0 && method %in% c("pearson", "spearman","kendall")) {
           suppressMessages(library(ppcor))
           if (partial==1) {
              PCOR <- ppcor::pcor(x,method = method)
           } else {
              PCOR <- ppcor::spcor(x,method = method)
           }
           mcor <- PCOR$estimate
           Mcorr <- as.matrix(mcor)
           p.value <- 2 * pnorm(-abs(PCOR$statistic))
          break
       }
       if (partial==0 && method %in% c("pearson", "spearman")) {
           suppressMessages(library(Hmisc))
           RCOR <- Hmisc::rcorr(x,type=method)
           Mcorr <- as.matrix(RCOR$r)
           diag(Mcorr) <- 1
           p.value <- RCOR$P
           break
       }
       if (partial==0  && method=="kendall") {
           Mcorr <- cor(x,method = method,use="pairwise")
           diag(Mcorr) <- 1
           statistic <- Mcorr/sqrt(abs(2 * (2 * (n - gp) + 5)/(9 * (n - gp) * (n - 1 - gp))))
           p.value <- 2 * pnorm(-abs(statistic))
           break
       }
       break
    }

    diag(p.value) <- 0
    list(r=Mcorr, P=p.value, n=n, gp=gp, method=method)
}

NetCorrSingle <- function (X, grp_level, pval, OUTNAME=NULL)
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

    Rdf <- mypcor(X, method=CMETH, partial=partial)

    R <- Rdf$r
    colnames(R) <- colnames(X)
    rownames(R) <- colnames(X)
    
    if (TCORR=="none") {
       P <- Rdf$P
    } else {
       P <- p.adjust(Rdf$P,method = TCORR)
    }
    Pm <- matrix(data=P,nrow=dim(R)[1],ncol=dim(R)[2],byrow=TRUE)
    colnames(Pm) <- colnames(X)
    rownames(Pm) <- colnames(X)
    P <- Pm

    # Upper correlation matrix
    cor_mat <- R
    cor_mat[ lower.tri(cor_mat, diag=TRUE) ]<- 0
    cor_mat_all <- cor_mat

    # Threshold applied on p-values
    cor_mat[ P==0 ] <- 1 # patch for the p-values that are equal to zero
    P[ P == 0 ] <- 1e-99 # patch for the p-values that are equal to zero
    P[ P > pval ] <- 0
    P[ is.na(P) ] <- 0
    P[ is.nan(P) ] <- 0
    diag(P) <- 0

    netData <- NULL
    CCNodes <- NULL
    vertice_colors <- NULL
    
    CRIT <- sum(P)
    if (CRIT>0) {
        # Put to zero correlations corresponding to p-values greater than the threshold
        cor_mat[ P==0 ] <- 0

        # Apply a threshold to the correlations if required
        if( flgthres>0 ) cor_mat[ abs(cor_mat)<corrthres ] <- 0

        # Generate the full correlation graph 
        graph <- graph.adjacency(cor_mat!=0, weighted=TRUE, mode="upper")

        # Save this full graph in a GraphML file format (for exporting in Cytoscape)
        if (! is.null(OUTNAME)) {
           OUTGRAPH <- paste0(OUTNAME,'.xml');
           write.graph(graph, OUTGRAPH, format="graphml")
        }

        S <- colnames(cor_mat)
        T <- rownames(cor_mat)
        V <- NULL
        if (FILTERVARS=='selvar' && nchar(PARVAL)>0) {
           for( i in 1:length(S))
             for( j in 1:length(T))
                if (cor_mat[i,j]!=0 && (S[i]==PARVAL || T[j]==PARVAL)) V <- rbind(V, c(S[i], T[j], cor_mat[i,j], P[i,j]))
           if (LEVVAR==2) {
             L2 <- na.omit(gsub(paste0("^",PARVAL,"$"), NA, unique(sort(c(V[,1],V[,2])))))
             for( i in 1:length(S))
               for( j in 1:length(T))
                  if (cor_mat[i,j]!=0 && (S[i] %in% L2 || T[j] %in% L2)) V <- rbind(V, c(S[i], T[j], cor_mat[i,j], P[i,j]))
           }
           V <- unique(t(apply(V, 1, function(v){ c( sort(v[1:2]),v[3:4] ) })))
        } else {
           for( i in 1:length(S))
             for( j in 1:length(T))
                if (cor_mat[i,j]!=0) V <- rbind(V, c(S[i], T[j], cor_mat[i,j], P[i,j]))
        }
        Source <- V[,1]
        Target <- V[,2]
        Corr <- as.numeric(V[,3])
        Pval <- as.numeric(V[,4])
        if (partial==2) Corr <- Corr/max(1, max(abs(Corr)))
        GroupLevel   <- rep(grp_level,length(Corr))

        if (length(Source)>0 && length(Target)>0 && length(Source)==length(Target)) {
           netData <- data.frame( Source=Source, Target=Target, 
                                  Corr=Corr, Pval=Pval, GroupLevel=GroupLevel, stringsAsFactors=FALSE)

           # Cross-Connectivity of Nodes
           V <- Source
           L <- simplify2array(lapply( unique(V), function(x){ sum(V %in% x) }))
           names(L) <- unique(V)
           
           V <- Target
           L2 <- simplify2array(lapply( unique(V), function(x){ sum(V %in% x) }))
           names(L2) <- unique(V)
           
           for( i in 1:length(L2))
              if (sum(names(L) %in% names(L2)[i])) {
                  L[names(L) %in% names(L2)[i]] <- L[names(L) %in% names(L2)[i]] + L2[i]
                  L2[i] <- 0
              }
           L <- c(L,L2[L2>0])
           L <- L[order(L, decreasing=TRUE)]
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
           cat("Group level ", grp_level,": NetCorr OK\n")
        }
    }
    if (is.null(netData)) {
        cat("Group level =", grp_level,"\n")
        cat("-- No significant correlations with the chosen p-value. Try to increase p.value and/or rerun without adjusting p.values\n")
    }

    list( netData=netData, CCNodes=CCNodes, vertice_colors=vertice_colors )
}

netPlot <- function(netData, vertice_colors, facname, grp_level, pval, partial, OUTFILE)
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
      type <- ifelse(partial==0,"Total","Partial")
      legendGraph <- "Correlation Network<br>"
      if (FILTERVARS=='selvar' && nchar(PARVAL)>0)
         legendGraph <- paste0(legendGraph,"Variable: ",PARVAL,"- Level=",LEVVAR,"<br>")
      legendGraph <- paste0(legendGraph, facname," - ",grp_level,": ", level1," vs ",level2,"<br>",type," correlations<br>p-value=",pval)
      net_plot(netData, vertice_colors=vertice_colors, link_colors=link_colors, legendGraph=legendGraph, OUTFILE=OUTFILE)
   } else {
      cat("Warning:",grp_level, ": the graph plotting was not done due to the excessive size of links ( >",PNGLIMIT_EDGES,")\n")
   }
}

main_launch<-function(input_data, colfac, pval)
{
    savePID()
    groups <- factors[,colfac]
    grp_levels<- levels(as.factor(groups))
    nbgrp <- length(grp_levels)
    if (FILTERVARS=='anova') input_data <- aovSel(input_data, groups, nbvar=NMAX, ptype=PTYPE, tcorr=TCORR)
    comb <- function(x, ...) {  mapply(rbind,x,...,SIMPLIFY=FALSE); }
    net <- foreach(i=1:nbgrp, .combine=comb, .multicombine=TRUE) %dopar% {
       sub_groups<-groups[which(groups %in% grp_levels[i])]
       X <- input_data[factors[,colfac] %in% sub_groups,]
       OUTNAME <- NULL
       if (xmlOut==1) OUTNAME <- sprintf("F%d_GraphML_%d",colfac-1,i);
       out <- NetCorrSingle(X, grp_levels[i], pval, OUTNAME)
       OUTFILE <- sprintf("F%d_NET_Graph_%d.html",colfac-1,i);
       if (!is.null(out$netData)) netPlot(out$netData, out$vertice_colors, colnames(factors)[colfac], grp_levels[i], pval, partial, OUTFILE)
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

if ( dim(X)[2]<PNGLIMIT_EDGES) {
    registerDoParallel(cores=2)
} else {
    registerDoParallel(cores=NCPU)
}

if (TSET=="alllevels") {
    savePID()

    OUTNAME <- NULL
    if (xmlOut==1) OUTNAME <- "GraphML"
    MAXV <- 100
    if ( (FILTERVARS=='anova') && (length(levels(fac.v2))>1 || length(levels(fac.v1))>1) ) {
       if (is.null(colnames(factors)) || NBFAC==1) TFAC2 <- 1
       X <- aovSel(X, factors[,TFAC2+1], nbvar=NMAX, ptype=PTYPE, tcorr=TCORR)
    }
    net <- NetCorrSingle(X, "All levels", PVAL, OUTNAME)
    if (!is.null(net$netData)) {
       OUTFILE <- "NET_Graph_Edges.txt"
       write.table(net$netData, OUTFILE, row.names=F, col.names=T, na="", quote=F, sep="\t")
       handsontable(OUTFILE)
       OUTFILE <- "NET_Connect.txt"
       write.table(net$CCNodes, OUTFILE, row.names=F, col.names=T, na="", quote=F, sep="\t")
       handsontable(OUTFILE)
       netPlot(net$netData, net$vertice_colors, "", "All levels", PVAL, partial, "NET_Graph.html")
    }

} else {

   # Depending on Factor selection
   if ( length(levels(fac.v2))>1 || length(levels(fac.v1))>1 ) {
      if (is.null(colnames(factors)))
         TFAC=1
      
      if (TFAC==1 || NBFAC==1)
          main_launch(X, colfac=fac1, PVAL)
      
      if (TFAC==2 && NBFAC==2)
          main_launch(X, colfac=fac2, PVAL)
      
      if (TFAC==0 && NBFAC==2) {
          colfac <- c(fac1, fac2)
          pit <- foreach(i=1:2) %dopar% { main_launch(X, colfac=colfac[i], PVAL); }
      }
   
   }

}

