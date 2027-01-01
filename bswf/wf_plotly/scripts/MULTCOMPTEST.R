if (LAUNCH==0) {
   print("NO ANOVA");
   quit();
}

########################################################################################
## Mean Comparison Test                                                               ##
########################################################################################
## Aim: Calculate pairwise comparisons between group levels with corrections for multiple testing.
##
## Settings:
##      - LAUNCH: boolean (if LAUNCH=0 the missing values treatment of is not done)
##      - matrix: a matrix with variables in columns and samples in rows.
##                 The first column contains the sample names
##      - factors: file input factors
##      - dataOut:the output result filename
##      - pval: p-value maximum reaches by the sum of the lowest p-values.
##      - nbvar: corresponds to the maximum number of selected variables.
##
## Dependency: package "reshape"
## Version 1.0 - Mars 2013 - CC DJ INRA BFP
########################################################################################

suppressMessages(library(foreach))
suppressMessages(library(doParallel))

PARSIZE <- 500

opar <- par()
par(fig=c(0, 1, 0, 1))
par(ps=6)
par(cex=1)

# Count the nb levels by group
Count_nblevels <- function(data, groups, grp_levs) {
    # Split the matrix by group
    new_mats <- c()
    for (ii in 1:length(grp_levs))
        new_mats[ii]<-list( data[which(groups==grp_levs[ii]),] )
    # Count nb levels by group
    simplify2array(lapply(1:length(new_mats), function(x) { nrow(new_mats[[x]])}))
}

MYTEST<-function(data,factors,fac,pval=0.05,nbvar=20,tcorr='fdr', ptype=0, paired=FALSE)
{
    savePID()
    Group <- as.factor(factors[,fac])
    grp_lev <- levels(Group)

    cond <- 1:nrow(data)
    nbgrp <- length(grp_lev)-1
    V <- Count_nblevels(data, factors[,fac], levels(as.factor(factors[,fac])))
    if(nbgrp==1 && length(which(V==1))>0) {
        cat('ERROR: at least one level correspond to only one sample:',paste(grp_lev[which(V==1)],collapse=', '),"\n")
        stop()
    }
    if(nbgrp>1 && length(which(V==1))>0) {
        cat('Warning: Some levels correspond to only one sample:',paste(grp_lev[which(V==1)],collapse=', '),"\n")
        grp_lev <- grp_lev[-which(V==1)]
        cond <- factors[,fac] %in% grp_lev
        Group <- as.factor( factors[cond, fac] )
        data <- data[ cond, ]
    }

    mlabels <- NULL
    for (i in 1:(length(grp_lev)-1)) {
        for (j in (i+1):(length(grp_lev))) {
            mlabels <- c( mlabels, paste0( grp_lev[i], ' - ', grp_lev[j] ) )
        }
    }

    MV <- t(simplify2array( lapply( 1:ncol(data), function(v) {  simplify2array(lapply( grp_lev, function(x) { mean(data[ factors[cond,fac] == x, v]) } )) }) ))
    colnames(MV) <- simplify2array(lapply( grp_lev, function(x) { paste0(x,'-Mean') } ))    
    SV <- t(simplify2array( lapply( 1:ncol(data), function(v) {  simplify2array(lapply( grp_lev, function(x) { sd(data[ factors[cond,fac] == x, v]) } )) }) ))
    colnames(SV) <- simplify2array(lapply( grp_lev, function(x) { paste0(x,'-Sd') } ))
    
    mytestfun <- function(k) {
        if (ptype==0) {
           mptt <- pairwise.t.test(data[,k], Group, p.adjust.method = tcorr, paired = paired )
           mp <- mptt$p.value
        } else {
           mpwct <- pairwise.wilcox.test(data[,k], Group, p.adjust.method = tcorr, paired = paired )
           mp <- mpwct$p.value
        }
        V <- NULL
        for (i in 1:(length(grp_lev)-1)) {
            for (j in i:(length(grp_lev)-1)) {
                V <- c( V, mp[j,i] )
            }
        }
        V
    }

    M <- NULL
    if (ncol(data)>=PARSIZE) {
        N1 <- round(ncol(data)/4)
        L <- list( c(1:N1), c((N1+1):(2*N1)), c((2*N1+1):(3*N1)), c((3*N1+1):ncol(data)))
        M <- foreach(n=1:length(L), .combine=rbind) %dopar% {
            Ml <- NULL; for ( m in 1:length(L[[n]]) ) Ml <- rbind(Ml, mytestfun(L[[n]][m]))
            Ml
        }
    } else {
        for ( k in 1:ncol(data) ) M <- rbind(M, mytestfun(k))
    }

    # Adjustment of p-value
    M <- apply(M, 2, function(v){ p.adjust(v, method = tcorr) })

    colnames(M) <- mlabels
    M2 <- apply(M, 2, function(v){ round(v*10^-round(log10(v)),3)*10^round(log10(v)) })
    M2[M2>0.05] <- ''

#    M2 <- round(M,5)
#    M2[M2>0.05] <- ''
#    M2[M2=="0"] <- '1e-99'

    selidx <- simplify2array(lapply( 1:nrow(M2), function (x) { ifelse(nchar(paste(M2[x,],collapse=""))>0,x,0) }))
    var.sel <- selidx[selidx>0]

    nbrep<-length(var.sel)
    if (nbrep>nbvar) { nv=nbvar } else { nv=nbrep }

    if (nv>1) {
       M2 <- as.matrix(M2[var.sel,])
       rownames(M2) <- colnames(data)[var.sel]
       M2 <- M2[ order(rownames(M2)), ]
    } else {
       M2 <- t(as.matrix(M2[var.sel, ]))
       rownames(M2) <- colnames(data)[var.sel]
    }
    OUTFILE <- sprintf("multcompt_Fac%d.txt",fac-1);
    write.table(t(as.matrix(c( 'Variables', mlabels ))), OUTFILE, quote=F, sep="\t", row.names=FALSE, col.names=FALSE, append = TRUE)
    write.table(M2, OUTFILE, quote=F, sep="\t", row.names=TRUE, col.names=FALSE, append = TRUE)
    handsontable(OUTFILE)

    MT <- cbind(MV, SV,M)
    rownames(MT) <- colnames(data)
    OUTFILE <- sprintf("multcompt_full_Fac%d.txt",fac-1);
    write.table(t(as.matrix(c( 'Variables', colnames(MT) ))), OUTFILE, quote=F, sep="\t", row.names=FALSE, col.names=FALSE, append = TRUE)
    write.table(MT, OUTFILE, quote=F, sep="\t", row.names=TRUE, col.names=FALSE, append = TRUE)
    handsontable(OUTFILE)

    MT <- NULL; M2 <- NULL
    gc()

    if (nv>0) {
       if (nbrep>nbvar) {
           M3 <- matrix(as.numeric(M),dim(M)[1], dim(M)[2])
           rownames(M3) <- colnames(data)
           ord.inx <- order( apply(M3, 1, sum), decreasing = FALSE);
           var.sel <- rownames(M3)[ord.inx[1:nv]]
       }

       metdata <- data[,var.sel]
       if (sortbyname && nv>1) {
           metdata <- metdata[,order(colnames(metdata))]
       }

       metdata <- cbind(c(1:length(factors[cond,fac])), factors[cond,fac], metdata)
       colnames(metdata)[1:2] <- c("ids","Levels")
       metdata <- as.data.frame(metdata, stringsAsFactors=FALSE)
       
       dfmat <- reshape2::melt(metdata, id.vars=c("ids","Levels"))
       dfmat$ids <- NULL
       dfmat$value <- as.numeric(dfmat$value)

       nbcol <- NBCOL
       nbrow <- trunc(nv/nbcol)
       if (nv %% nbcol) nbrow <- nbrow + 1

       g <- ggplot(dfmat, aes(x=Levels, y=value, group=Levels)) +
            geom_boxplot(aes(fill=Levels)) + 
            facet_wrap(vars(variable), scales = "free_y", ncol=NULL, nrow=nbrow) +
            labs(x="") + theme_light() + scale_fill_manual(values = fac.colors[[fac]], name=colnames(factors)[fac]) +
            theme( axis.text.x = element_blank(), strip.text.x = element_text(size=FSIZE, color="black",face="bold.italic") ) 

       cat("FAC",fac-1," : NV =",nv,", nbcol =",nbcol,", nbrow =",nbrow,"\n")
       gHEIGHT2 <- max(gHEIGHT*round(nbrow/4,1),gHEIGHT/2)
       ggsave_plotly(sprintf("multcompt_Fac%d.html",fac-1), g, width = 1.2*gWIDTH, height = gHEIGHT2)
    }

}

cat('NBFAC =',NBFAC,"\n")
matrix <- dataInMat[,-1]

if ( ncol(matrix) < PARSIZE ) {
    registerDoParallel(cores=2)
} else {
    registerDoParallel(cores=NCPU)
}

paired <- ifelse(PAIRED==0, FALSE, TRUE)

if (assoc1==1 && dim(association)[1]>1) {
    cat('Merge Variables in the same Cluster\n')
    matrix <- get_Clusters(matrix, MAGGLO)
}

repeat {
    if (is.null(colnames(factors)))
       TFAC=1

    if (TFAC==1 || NBFAC==1) {
       MYTEST(matrix,factors,fac1,PVAL,NMAX,TCORR,PTYPE, paired)
       break
    }

    if (NBFAC==1) break

    if (TFAC==2) {
       MYTEST(matrix,factors,fac2,PVAL,NMAX,TCORR,PTYPE, paired)
       break
    }
    
    pit <- foreach(ind=fac1:fac2) %dopar% MYTEST(matrix,factors,ind,PVAL,NMAX,TCORR,PTYPE, paired);
    break
}

