if (LAUNCH==0) {
   print("NO ANOVA");
   quit();
}

########################################################################################
## ANOVA                                                                              ##
########################################################################################
## Aim: Analysis of variance for one or two factors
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

#WARNING: R provides Type I sequential SS, not the default Type III marginal SS reported by SAS and SPSS.
# In a nonorthogonal design with more than one term on the right hand side of the equation order will matter
# (i.e., A+B and B+A will produce different results)!
# We will need use the drop1( ) function to produce the familiar Type III results. It will compare each term with the full model.
# summary(fit) # display Type I ANOVA table
# drop1(fit,~.,test="F") # type III SS and F Tests
# cf http://www.statmethods.net/stats/anova.html

suppressMessages(library(foreach))
suppressMessages(library(doParallel))
suppressMessages(library(reshape2))

PARSIZE <- 500

opar <- par()
par(fig=c(0, 1, 0, 1))
par(ps=6)
par(cex=1)

MYANOVA<-function(data,factors,fac,pval=0.05,nbvar=20,tcorr='fdr', ptype=0)
{
    savePID()
    if (ptype==0) {
       aov.fac <- function(x) {unlist(summary(aov(x ~ factors[,fac])), use.names=F)[c(1,3,4,7,9)]; }
       R2.lab <- "Expl. Var."
    } else {
       Group <- as.factor(factors[,fac])
       aov.fac <- function(x) { as.numeric(unlist(kruskal.test(x ~ Group), use.names=F)[c(1,3)]); }
       R2.lab <- "Chi-2"
    }
    if (dim(data)[2]>PARSIZE) {
        aov.vec <- foreach(i=1:dim(data)[2], .combine=rbind) %dopar% { aov.fac(data[,i])  }
    } else {
        aov.vec<-t(apply(as.matrix(data), 2, aov.fac));
    }
    if (ptype==0) {
       SumSq <- aov.vec[,2:3]
       F.vec <- aov.vec[,c(1,4)]
       aov.vec <- aov.vec[,5]
       if (class(SumSq)=="matrix") {
          R2.vec <- t(apply(SumSq, 1, function(v){ v[1]/sum(v[1:2]) }))
       } else {
          R2.vec <- SumSq[1]/sum(SumSq[1:2])
       }
    } else {
       R2.vec <- aov.vec[,1]
       aov.vec <- aov.vec[,2]
    }
    if(tcorr != "none")
        aov.vec <- p.adjust(aov.vec, tcorr)
    ord.inx <- order(as.numeric(aov.vec), decreasing = FALSE);
    R2.vec <- as.matrix(R2.vec[ord.inx]);
    aov.vec <- as.matrix(aov.vec[ord.inx]);
    if (dim(data)[2]==1) {
        rownames(aov.vec) <- colnames(data)
    } else {
        rownames(aov.vec) <- colnames(data[,ord.inx])
    }
    colnames(aov.vec) <- "P-value"

    OUTFILE <- sprintf("anova_Fac%d.txt",fac-1);
    aov.mat <- cbind(aov.vec, R2.vec)
    colnames(aov.mat) <- c("P-value", R2.lab)
    if (ptype==0) {
        F.vec <- as.matrix(F.vec[ord.inx,]);
        rownames(F.vec) <- rownames(aov.vec);
        aov.mat <- cbind(aov.vec, F.vec, R2.vec)
        colnames(aov.mat) <- c("P-value", "Df", "F-value", R2.lab)
    }

    saveMat(aov.mat,OUTFILE)
    handsontable(OUTFILE)

    aov.vec2 <- aov.vec[!is.na(aov.vec)]
    aov.sel <- aov.vec2[as.numeric(aov.vec2)<pval]
    nbrep<-length(aov.sel)
    nblevels <- length(levels(as.factor(factors[,fac])))

    nout <- min(nbvar, dim(data)[2])
    OUTFILE <- sprintf("dataAOV_Fac%d.txt",fac-1)
    outmat <- cbind(factors,as.matrix(data[,rownames(aov.vec)[c(1:nout)]]))
    write.table(outmat, OUTFILE, row.names=F, col.names=T, na="", sep="\t")
    handsontable(OUTFILE)

    if (nbrep>nbvar) { nv=nbvar } else { nv=nbrep }
    cat(sprintf("anova_Fac%d",fac-1),": Significant variables =",nv,"\n")

    if (nv>0) {
       metdata <- as.matrix(data[,rownames(aov.vec)[c(1:nv)]])
       colnames(metdata) <- rownames(aov.vec)[c(1:nv)]
       if (sortbyname && nv>1) metdata <- metdata[,order(colnames(metdata))]
       
       metdata <- cbind(c(1:length(factors[,fac])), factors[,fac], metdata)
       colnames(metdata)[1:2] <- c("ids","Levels")
       metdata <- as.data.frame(metdata, stringsAsFactors=FALSE)
       
       dfmat <- reshape2::melt(metdata, id.vars=c("ids","Levels"))
       dfmat$ids <- NULL
       dfmat$value <- as.numeric(dfmat$value)

       nbcol <- NBCOL
       g <- ggplot(dfmat, aes(x=Levels, y=value, group=Levels)) +
            geom_boxplot(aes(fill=Levels)) + 
            facet_wrap(vars(variable), scales = "free_y", ncol=nbcol) +
            labs(x="") + theme_light() + scale_fill_manual(values = fac.colors[[fac]], name=colnames(factors)[fac]) +
            theme( axis.text.x = element_blank(), strip.text.x = element_text(size=FSIZE, color="black",face="bold.italic") ) 

       nbrow <- round(nv/nbcol)+1
       gHEIGHT2 <- max(gHEIGHT*round(nbrow/4,1),gHEIGHT/2)
       ggsave_plotly(sprintf("anova_Fac%d.html",fac-1), g, width = 1.2*gWIDTH, height = gHEIGHT2)
    }
}

cat('NBFAC =',NBFAC,"\n")

if ( dim(matrix)[2]<PARSIZE) {
    registerDoParallel(cores=2)
} else {
    registerDoParallel(cores=NCPU)
}

if (assoc1==1 && dim(association)[1]>1) {
    cat('Merge Variables in the same Cluster\n')
    matrix <- get_Clusters(matrix, MAGGLO)
}

repeat {
    if (is.null(colnames(factors)))
       TFAC=1

    if (TFAC==1 || NBFAC==1) {
       MYANOVA(matrix,factors,fac1,PVAL,NMAX,TCORR,PTYPE)
       break
    }

    if (NBFAC==1) break

    if (TFAC==2) {
       MYANOVA(matrix,factors,fac2,PVAL,NMAX,TCORR,PTYPE)
       break
    }

    pit <- foreach(i=fac1:fac2) %dopar% { MYANOVA(matrix,factors,i,PVAL,NMAX,TCORR,PTYPE); }
    break
}


