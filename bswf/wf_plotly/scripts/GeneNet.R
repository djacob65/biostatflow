## GeneNet.R ##
if (LAUNCH==0) {
   print("NO GeneNet");
   quit();
}
#######################################################################################
## GeneNet                                                                          ##
#######################################################################################
## Aim: Analyzes gene expression (time series) data with focus on the inference of gene networks.
##      In particular, GeneNet implements the methods of Schaefer and Strimmer (2005a,b,c) 
##      and Opgen-Rhein and Strimmer (2006, 2007) for learning large-scale gene association networks
##      (including assignment of putative directions).
##
##
## Dependency: GeneNet, igraph, networkD3
## Version 1.0 - Dec 2018 - CC Daniel Jacob
########################################################################################

CHARGE <- 300*(gravity-1)-30
FDR <- 1
PNGLIMIT_EDGES <- 250
IMGTYPE <- "png"
MAXV <- 10
METH <- "static"
NSIZE <- 100
NLOOP <- 3
#assocol <- 0

if (ENRATIOMAX<1) ENRATIOMAX <- 1

#-----------------------------------------------
 suppressMessages(library(foreach))
 suppressMessages(library(doParallel))
 suppressMessages(library(GeneNet))
 suppressMessages(library(ggplot2))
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

get_estim_edges <- function(X, lambda, qval, method)
{
    sink("/dev/null")
       test.res <- network.test.edges(ggm.estimate.pcor(X,lambda=lambda, method = method),fdr=TRUE,direct=FALSE,plot=FALSE)
       test.res <- test.res[ test.res$qval <= qval, ]
    sink()
    c( sum(test.res$qval <= qval), length( unique(sort( c( test.res$node1, test.res$node2 ) ))) )
}

find_lambda_for_max_edges <- function(X, qval=0.05, method="static", lambda_lim=c(0.001,0.3), n=100, nloop=3)
{
    V_nmax <- NULL
    for( i in 1:nloop) {
       dl <- (max(lambda_lim)-min(lambda_lim))/(n+1)
       lambda_seq <- seq(from=min(lambda_lim), to=max(lambda_lim), by=dl)
       L <- simplify2array(lapply( lambda_seq, function(l) { get_estim_edges(X, l, qval, method) } ))
       iset <- which(L[2,]<2)
       if( sum(iset)>0 ) {
          inv_iset <- !(1:length(L[1,]) %in% iset)
          lambda_seq <- lambda_seq[inv_iset]; L <- L[, inv_iset]
       }
       V_nmax <- rbind(V_nmax, cbind(lambda_seq, t(L), L[1,]/L[2,] ))
       if ( sum(which(t(L)[,1] == max(t(L)[,1])))==0) break
       lambda_nmax <- lambda_seq[which(t(L)[,1] == max(t(L)[,1]))[1]]
       lambda_lim <- c(0.1*lambda_nmax, 1.5*lambda_nmax)
    }
    V_nmax
}

plot_Edges_vs_lambda <- function(edges_lambda, OUTIMG, label)
{
   breaks <- 10^(-5:0)
   breaks <- sort(c(breaks, breaks/2, breaks/5))
   minor_breaks <- rep(1:9, 21)*(10^rep(-10:10, each=9))
   g <- ggplot(edges_lambda, aes(x = lambda)) + 
       geom_line(aes(y = nbegdes, colour="Edges")) +
       geom_line(aes(y = nbnodes, colour="Nodes")) +
       scale_x_log10(breaks = breaks, minor_breaks = minor_breaks) +
       annotation_logticks(sides = "b") +
       labs(y = "Nb of Edges / Nb of Nodes", x = "Lambda", colour = label) +
       theme_light() + theme(legend.position="top")
   ggsave_plotly(OUTIMG, g)
}

GeneNet <- function (X, grp_level, qval)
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

    n <- dim(X)[1]
    p <- dim(X)[2]

    edges_lambda <- NULL
    lambdaStandard <- ifelse(p > sqrt(n), sqrt(2*log(p/sqrt(n))/n), 0.3)
    if (fplotEdge || lambdaMode==1) {
       cat("Group level ", grp_level,": find lambda for Max Edges ... \n")
       lambda <- lambdaStandard
       if(lambdaMode==2) lambda <- max( lambda, lambdaUser )
       edges.out <- find_lambda_for_max_edges(X, qval, method=METH, lambda_lim=c(0.001,max( 0.3, lambda)), n=NSIZE, nloop=NLOOP)
       edges_lambda <- data.frame( lambda=edges.out[,1], nbegdes=edges.out[,2], nbnodes=edges.out[,3], stringsAsFactors=FALSE )
    }
    if(lambdaMode==0) {
        lambda <- lambdaStandard
    }
    if(lambdaMode==1) {
        l1 <- which(edges.out[,4]<=ENRATIOMAX)
        l2 <- which(edges.out[,4]>=(1/ENRATIOMAX))
        if (sum(l1 %in% l2)>0) {
            edges.out <- edges.out[l1[l1 %in% l2],]
            IDS <- which(edges.out[,2]==max(edges.out[,2]))
            if (length(IDS)>1) { V <- edges.out[IDS,][1,] } else { V <- edges.out[IDS,] }
            lambda <- V[1]
            cat("Group level ", grp_level,": Edges =",V[2],", Nodes =",V[3],", Edges/Nodes ratio =",round(V[4],2),"\n")
        } else {
            if ( sum(which(edges.out[,4]==min(edges.out[,4]))) ) {
                V <- edges.out[which(edges.out[,4]==min(edges.out[,4]))[1], ]
                lambda <- V[1]
                cat("Group level ", grp_level,": Warning: No lambda found for specified criterion; use lambda found for the min Edges/Nodes ratio\n")
                cat("Group level ", grp_level,": Edges =",V[2],", Nodes =",V[3],", Edges/Nodes ratio =",round(V[4],2),"\n")
            } else {
                cat("Group level ", grp_level,": Warning: No lambda found for specified criterion; use lambda standard instead\n")
                lambda <- lambdaStandard
            }
        }
    }
    if(lambdaMode==2) {
        lambda <- lambdaUser
    }
    cat("Group level ", grp_level,": lambda =",round(lambda,6),"\n")

    netData <- NULL
    CCNodes <- NULL
    vertice_colors <- NULL

    CRIT <- 0

    set.seed(123)
    tryCatch({
       sink(stderr(), type="output")
       out.all <- network.test.edges(ggm.estimate.pcor(X,lambda=lambda, method=METH), fdr=TRUE, direct=FALSE, plot=FALSE, verbose=FALSE)
       sink()

       CRIT <- sum(out.all$qval<qval)
       if (is.na(CRIT) || CRIT==0) {
           cat("Group level =", grp_level,"\n")
           cat("-- No significant dependence with the chosen p-value. Try to increase p.value and/or rerun without adjusting p.values\n");
       } else {
           out <- extract.network(out.all, method.ggm="qval", cutoff.ggm=qval, verbose=FALSE)
           Source <- colnames(X)[out$node1]
           Target <- colnames(X)[out$node2]
           if (FILTERVARS=='selvar' && nchar(PARVAL)>0) {
              V <- NULL
              for( i in 1:length(Source) ) {
                 S <- Source[i]; T <- Target[i]
                 if (out$pcor[i]!=0 && (S==PARVAL || T==PARVAL)) 
                    V <- rbind(V, c(S, T, out$pcor[i], out$qval[i], out$pval[i], out$prob[i]))
              }
              if (LEVVAR==2) {
                 L2 <- na.omit(gsub(paste0("^",PARVAL,"$"), NA, unique(sort(c(V[,1],V[,2])))))
                 for( i in 1:length(Source) ) {
                    S <- Source[i]; T <- Target[i]
                    if (out$pcor[i]!=0 && (S %in% L2 || T %in% L2))
                       V <- rbind(V, c(S, T, out$pcor[i], out$qval[i], out$pval[i], out$prob[i]))
                 }
              }
              netData <- data.frame( Source=V[,1], Target=V[,2], Corr=as.numeric(V[,3]), 
                                     qval=as.numeric(V[,4]), pval=as.numeric(V[,5]), prob=as.numeric(V[,6]), 
                                     GroupLevel=rep(grp_level,nrow(V)), stringsAsFactors=FALSE)
           } else {
              netData <- data.frame( Source=Source, Target=Target, 
                                     Corr=out$pcor, qval=out$qval, pval=out$pval, prob=out$prob, 
                                     GroupLevel=rep(grp_level,length(out$pcor)), stringsAsFactors=FALSE)
           }

           # Cross-Connectivity of Nodes
           L <- c(netData$Source,netData$Target)
           L <- L[order(L, decreasing=F)]
           Nodes <- unique(L)
           L <- simplify2array(lapply( Nodes, function(x) { sum(L==x) }))
           names(L) <- Nodes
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
           cat("Group level ", grp_level,": OK\n")
       }
    } , error = function(err) {
           cat("Group level ", grp_level,": ERROR :",paste(err,collapse=", "),"\n")
    })    
    list( netData=netData, CCNodes=CCNodes, edges_lambda=edges_lambda, lambda=lambda, vertice_colors=vertice_colors )
}

netPlot <- function(netData, vertice_colors, facname, grp_level, qval, lambda, OUTFILE)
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
      legendGraph <- paste0("GeneNet<br>")
      if (FILTERVARS=='selvar' && nchar(PARVAL)>0)
         legendGraph <- paste0(legendGraph,"Variable: ",PARVAL,"- Level=",LEVVAR,"<br>")
      legendGraph <- paste0(legendGraph, facname," - ",grp_level,": ", level1," vs ",level2,"<br>q-value=",qval,"<br>lambda=",round(lambda,4))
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
       out <- GeneNet(X, grp_levels[i], qval)
       OUTFILE <- sprintf("F%d_NET_Graph_%d.html",colfac-1,i);
       OUTIMG <- sprintf("F%d_NET_Edges_%d.html",colfac-1,i);
       if (!is.null(out$edges_lambda) && fplotEdge) plot_Edges_vs_lambda(out$edges_lambda, OUTIMG, grp_levels[i])
       if (!is.null(out$netData)) netPlot(out$netData, out$vertice_colors, colnames(factors)[colfac], grp_levels[i], qval, out$lambda, OUTFILE)
       list( netData=out$netData, CCNodes=out$CCNodes )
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
    MAXV <- 25
    if ( (FILTERVARS=='anova') && (length(levels(fac.v2))>1 || length(levels(fac.v1))>1) ) {
       if (is.null(colnames(factors)) || NBFAC==1) TFAC2 <- 1
       X <- aovSel(X, factors[,TFAC2+1], nbvar=NMAX, ptype=PTYPE, tcorr=TCORR)
    }
    net <- GeneNet(X, "All levels", QVAL)
    if (!is.null(net$netData)) {
       netPlot(net$netData, net$vertice_colors, "", "All levels", QVAL, net$lambda, "NET_Graph.html")
       OUTFILE <- "NET_Graph_Edges.txt"
       write.table(net$netData, OUTFILE, row.names=F, col.names=T, na="", quote=F, sep="\t")
       handsontable(OUTFILE)
    }
    if (!is.null(net$CCNode)) {
       OUTFILE <- "NET_Connect.txt"
       write.table(net$CCNodes, OUTFILE, row.names=F, col.names=T, na="", quote=F, sep="\t")
       handsontable(OUTFILE)
    }
    if (!is.null(net$edges_lambda) && fplotEdge) {
       plot_Edges_vs_lambda(net$edges_lambda, "NET_Edges.html", "All levels")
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
