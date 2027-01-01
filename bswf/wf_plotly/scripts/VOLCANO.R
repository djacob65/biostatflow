## VOLCANO.R ##
if (LAUNCH==0) {
   print("NO VOLCANO");
   quit();
}
#######################################################################################
## VOLCANO-PLOT
#######################################################################################
## Aim: Produces a volcano plot
##
##    Author:    Amsha Nahid, Jairus Bowne, Gerard Murray (Metabolomics Australia)
##
##    Notes:    Group value for control must be alphanumerically first
##              Script will return an error if there are more than 2 groups
## Dependency:
## Version 1.0 - mars 2012 - Adapted by Daniel Jacob
########################################################################################

suppressMessages(library(foreach))
suppressMessages(library(doParallel))

PARSIZE <- 500

fontfold <- 1.0
cex_val <- 1.2
LS <- LS/2
par(ps=2*LS)
par(cex=1)
labcex_val=1.2*(LS-1)/5.0+0.8
ptscex_val=2.0*(LS-1)/5.0+1.0
TLOG <- 0

# Count the nb levels by group
Count_nblevels <- function(data, groups, grp_levs) {
    # Split the matrix by group
    new_mats <- c()
    for (ii in 1:length(grp_levs))
        new_mats[ii]<-list( data[which(groups==grp_levs[ii]),] )
    # Count nb levels by group
    simplify2array(lapply(1:length(new_mats), function(x) { nrow(new_mats[[x]])}))
}

volcano_calc<-function(data,groups,grp_levs,ptype=0) {

    # Split the matrix by group
    new_mats <- c()
    for (ii in 1:length(grp_levs))
        new_mats[ii]<-list( data[which(groups==grp_levs[ii]),] )

    #
    #  Calculate the means
    #
    means <- t(simplify2array( lapply(1:length(new_mats), function(x) { apply(new_mats[[x]],2,mean,na.rm=TRUE) }) ))
    dimnames(means) <- list(grp_levs,colnames(data))

    #
    #  Calculate the fold change
    #
    folds<-t(apply(means, 1, function(x) { x/means[1,] } ))
    dimnames(folds) <- list(rownames(means),colnames(means))

    #
    #  t-test P value data
    #
    # Prepare an empty matrix
    pvals<-matrix(nrow=ncol(data), ncol=1, dimnames=list(colnames(data),"P-Value"))
    fac <- as.factor( c( rep(grp_levs[1],length(new_mats[[1]][,1])), rep(grp_levs[2],length(new_mats[[2]][,1])) ) )

    #
    #    Perform the t-Test 
    #
    pvals[,1] <- foreach(ii=1:nrow(pvals), .combine=c) %dopar% {
        if (ptype==0) {
           v <- t.test( new_mats[[1]][,ii], new_mats[[2]][,ii] )$p.value
        } else {
           x <- c( new_mats[[1]][,ii], new_mats[[2]][,ii] )
           g <- c( rep("A",length(new_mats[[1]][,ii])), rep("B",length(new_mats[[2]][,ii])) )
           v <- wilcox.test( x ~ g )$p.value
        }
        v
    }

    # returns p-values adjusted using TCORR method .
    if (TCORR != 'none') {
        padj <-  p.adjust(pvals[,1] , method = TCORR)
        pvals[,1] <- padj
    }

    # Generate folds/pvals list for output table
    data_table<-cbind(folds[2,],pvals)

    # Clean list : remove 'inf' & 'NaN'
    folds.clean <- folds[,(is.finite(data_table)[,1] & is.finite(data_table)[,2])==TRUE]
    pvals.clean <- as.matrix(pvals[(is.finite(data_table)[,1] & is.finite(data_table)[,2])==TRUE,])

    output <- list(folds.clean,pvals.clean,grp_levs)
    names(output)<-c("folds", "pvals","grp_levs");
    output

}

#
#    Plot data
#
# Define a function, since it's rather involved
volcano_plot<-function(OUTFILE, folds, pvals, grp_levs) {
    log2FT <- log2(FOLD)
    log10P <- -log10(PVAL)

    # creating color palette
    cols <- c("red", "blue", "orange", "purple")
    if (assoc1==1 && assocm==0) {
        CL <- unique(sort(association[,2]))
        cols <- c( sample(rainbow(length(CL), s=0.8, v=0.75)), "orange", "purple", "grey")
    }
    names(cols) <- cols

    M <- NULL
    for (ii in 1:length(pvals)) {
       if (folds[ii]==Inf) { next; }
       fplot <-1
       ftext <-""
       psize <- 0.1
    
       tryCatch({ while(1) {
          # If P > 0.05; not significant: purple
          if (-log10(pvals[ii])<log10P) { pcolor <- "purple"; break; }
    
          ftext <- rownames(pvals)[ii]; psize <- 0;
    
          # if it's greater than FOLD decrease: blue
          if (log2(folds[ii])<(-log2FT)) { pcolor<-"blue"; break; }
    
          # if it's greater than FOLD increase: red
          if (log2(folds[ii])>log2FT) { pcolor<-"red"; break; }
    
          # Otherwise, it's significant but didn't change much: orange
          psize <- 0.1; ftext<-""; pcolor<-"orange"; break;
       }}, 
       error = function(e) { fplot <- 0; })
       if (assoc1==1 && assocm==0 && pcolor %in% c("blue", "red")) {
           pcolor <- "grey"
           if (sum(which(ftext==CL))>0) pcolor <- cols[which(ftext==CL)]
       }
       if (fplot==1) {
           M <- rbind( M, c( ftext, pcolor, log2(folds[ii]), -log10(pvals[ii]), psize ) )
       }
    }
    dfVol <- data.frame( label=M[,1], pcolor=M[,2], folds=as.numeric(M[,3]), pvals=as.numeric(M[,4]), psize=as.numeric(M[,5]), stringsAsFactors=FALSE )

    # Make a basic ggplot2 object
    g <- ggplot(dfVol, aes(x = folds, y = pvals)) + scale_colour_manual(values = cols) +
         ggtitle(label = sprintf("Volcano Plot: %s (ref.) vs. %s",grp_levs[1],grp_levs[2])) +
         geom_point(aes(color = pcolor), size = 1, na.rm = T) + geom_text(aes(label=label, color=pcolor), size=3) + 
         scale_y_continuous(trans = "log1p") +
         theme_bw(base_size = 14) + theme(legend.position = "none") + 
         xlab("log2(Fold Change)") + ylab("-log10(pval)") +
         geom_hline(yintercept = log10P, colour="green4", linetype="dashed") + 
         geom_vline(xintercept = log2FT, colour="red2", linetype="dashed") + 
         geom_vline(xintercept = -log2FT, colour="red2", linetype="dashed")
    ggsave_plotly(OUTFILE, g)
}

volcano_launch<-function(input_data, colfac, gr_ref, ptype=0) {
    savePID()
    groups <- factors[,colfac]
    grp_levels<- levels(as.factor(groups))
    nbgrp <- length(grp_levels)-1
    VARSELECT <- NULL
    OUTIMG <- sprintf("F%d_VolcanoPlot.html",colfac-1);
    if (nbgrp==0) {
        cat('ERROR:',colnames(factors)[colfac],"factor as only one level\n")
    } else {
       flg_ref <- 0
       if (nchar(gr_ref) && sum(gr_ref==grp_levels)>0) {
         cat(paste0(colnames(factors)[colfac]," : Use level '",gr_ref,"' as reference\n"))
         grp_levels <- c(grp_levels[gr_ref==grp_levels],grp_levels[!(gr_ref==grp_levels)])
         flg_ref <- 1
       }
    }
    # Only two levels
    if (nbgrp==1) {
      V <- Count_nblevels(input_data, groups,grp_levels)
      if(length(which(V==1))>0) {
          cat('ERROR: at least one level correspond to only one sample:',paste(grp_levels[which(V==1)],collapse=', '),"\n")
          stop()
      }
      # Compute Folds vs P-values
      volcano <- volcano_calc(input_data, groups, grp_levels, ptype=0)
      # Plot the volcano
      attach(volcano)
         volcano_plot(OUTIMG, t(folds)[,2], pvals, grp_levs)
         data_table<-cbind(folds[2,],pvals)
         colnames(data_table)<-c("folds", "pvals");
      detach(volcano)

      # Save the result table
      OUTFILE <- sprintf("F%d_VolcanoPlot.txt",colfac-1);
      saveMat(data_table,OUTFILE)
      handsontable(OUTFILE)

      sub_table1 <- data_table[data_table[,2]<PVAL, ]
      sub_table2 <- rbind( sub_table1[sub_table1[,1]>FOLD,], sub_table1[sub_table1[,1]<(1/FOLD), ] )
      VARSELECT <- sub_table2[order(sub_table2[,1]), ]
      OUTFILE <- sprintf("F%d_varselect.txt",colfac-1);
      saveMat(VARSELECT,OUTFILE)
      handsontable(OUTFILE)
    }
    # More than two levels
    if (nbgrp>1) {
      V <- Count_nblevels(input_data, groups,grp_levels)
      if (flg_ref && V[1]==1) {
          cat(paste0("ERROR: the reference level '",grp_levels[1],"' has only one sample\n"))
          stop()
      }
      if(length(which(V==1))>0) {
          cat('Warning: Some levels correspond to only one sample:',paste(grp_levels[which(V==1)],collapse=', '),"\n")
          grp_levels <- grp_levels[-which(V==1)]
          nbgrp <- nbgrp - length(which(V==1))
      }
      # For each subgroup
      data_table <- foreach(i=1:nbgrp, .combine=cbind) %dopar% {
           # Compute Folds vs P-values
           if (flg_ref) {
               sub_group_levels<-c(grp_levels[1], grp_levels[i+1])
           } else {
               sub_group_levels<-c(grp_levels[i], grp_levels[i+1])
           }
           sub_groups<-groups[which(groups %in% sub_group_levels)]
           volcano <- volcano_calc(input_data[factors[,colfac] %in% sub_groups,],sub_groups,sub_group_levels,ptype=0)
           # Plot the volcano
           attach(volcano)
              OUTIMG <- sprintf("F%d_VolcanoPlot_%d.html",colfac-1,i);
              volcano_plot(OUTIMG, t(folds)[,2], pvals, grp_levs)
              # get the result
              data_table <- NA*rep(1:dim(input_data)[2])%*% t(NA*rep(1:2))
              rownames(data_table) <- colnames(input_data)
              data_table[(rownames(data_table) %in% rownames(pvals)),1] <- t(folds[2,])
              data_table[(rownames(data_table) %in% rownames(pvals)),2] <- pvals
           detach(volcano)
           colnames(data_table) <- c( sprintf("Folds_%d",i), sprintf("P-values_%d",i) );
           data_table
      }
      level_names <- NULL
      for(i in 1:nbgrp)
           if (flg_ref) {
               level_names <- rbind(level_names, c(grp_levels[1], grp_levels[i+1]))
           } else {
               level_names <- rbind(level_names, c(grp_levels[i], grp_levels[i+1]))
           }
      colnames(level_names) <- c( "Reference level", "Target level" );
      rownames(level_names) <- c(1:nbgrp)

      # Save the result:
      OUTFILE <- sprintf("F%d_VolcanoPlot.txt",colfac-1);
      saveMat(na.omit(data_table),OUTFILE)
      handsontable(OUTFILE)

      OUTFILE <- sprintf("F%d_Index.txt",colfac-1);
      saveMat(level_names,OUTFILE, firstlabel='Id')
      handsontable(OUTFILE)
    }
}

#
#  MAIN
#
prev_nbvars<-dim(matrix)[2]

# Get Data before Normalization/Scaling
cat('Get Data before Normalization\n')
if (USE_DT==1) {
   dataMat <- fread(paste0(dirname(getwd()),'/p4/data4.',SEPEXT), dec=".",sep=SEPCHAR, verbose=F, showProgress=F, data.table=F)
} else {
   dataMat <- read.delim(paste0(dirname(getwd()),'/p4/data4.',SEPEXT),as.is=TRUE,dec=".",sep=SEPCHAR, comment.char="#")
}


repet <- dataMat[,1]
dataMat <- dataMat[,-1]
nbvars<-dim(dataMat)[2]

nbzero <- length(dataMat[dataMat==0])
minval <- min(dataMat[dataMat>0])
if (nbzero>0) dataMat[dataMat==0] <- abs( rnorm( nbzero, 0.1*minval, 0.01*minval ) )


foldlbl <- sprintf("%3.1f",FOLD)
methlbl <- ifelse (PTYPE==0, 'T-test', 'Wilcox Test')

if ( dim(matrix)[2]<PARSIZE) {
    registerDoParallel(cores=2)
} else {
    registerDoParallel(cores=NCPU)
}

if (assoc1==1 && dim(association)[1]>1) {
    if (assocm) {
        cat('Merge Variables in the same Cluster\n')
        dataMat <- get_Clusters(dataMat,MAGGLO)
    } else {
        colnames(dataMat) <- get_ClusterNames(colnames(dataMat))
    }
}

# VolcanoPlot, Depending on Factor selection
repeat {
    if (is.null(colnames(factors)))
       TFAC=1

    if ( (TFAC==1 || NBFAC==1) && length(levels(fac.v1))>1 ) {
       volcano_launch(dataMat, fac1, FAC1REF, ptype=PTYPE)
       break
    }

    if (NBFAC==1) break

    if (TFAC==2 && length(levels(fac.v2))>1) {
       volcano_launch(dataMat, fac2, FAC2REF, ptype=PTYPE)
       break
    }

    pit <- foreach(fac=fac1:fac2) %dopar% { volcano_launch(dataMat, fac, ifelse(fac==fac1, FAC1REF, FAC2REF), ptype=PTYPE); }
    break
}
