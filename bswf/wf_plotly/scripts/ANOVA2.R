########################################################################################
## ANOVA                                                                              ##
########################################################################################
## Aim: Analysis of variance for one or two factors
##
## Settings:
##      - LAUNCH: boolean (if LAUNCH=0 the treatment is not done)
##      - matrix: a matrix with variables in columns and samples in rows.
##                 The first column contains the sample names
##      - factors: file input factors
##      - dataOut:the output result filename
##      - interaction: a boolean to declare if there is an interaction between the 2 factors (TRUE) or not (FALSE).
##      - pval: p-value maximum reaches by the sum of the lowest p-values.
##      - nbvar: corresponds to the maximum number of selected variables.
##
## Version 1.0 - Oct 2010 - CC DJ CBiB
########################################################################################

#WARNING: R provides Type I sequential SS, not the default Type III marginal SS reported by SAS and SPSS.
# In a nonorthogonal design with more than one term on the right hand side of the equation order will matter
# (i.e., A+B and B+A will produce different results)!
# We will need use the drop1( ) function to produce the familiar Type III results. It will compare each term with the full model.
# summary(fit) # display Type I ANOVA table
# drop1(fit,~.,test="F") # type III SS and F Tests
# cf http://www.statmethods.net/stats/anova.html

suppressMessages(library(limma))
suppressMessages(library(reshape2))

if (LAUNCH==0) {
   print("NOANOVA");
   quit();
}
if (NBFAC<2) {
   print("NOANOVA");
   quit();
}

opar <- par()
par(fig=c(0, 1, 0, 1))
par(ps=6)
par(cex=1)

balance_data <- function(data, factors)
{
   meandata <- NULL
   meanfac <- NULL
 # Replace Intensities by their Mean, Median, Max and Min values
   for ( i in 1:length(levels(fac.v1)) ) {
      for ( j in 1:length(levels(fac.v2)) ) {
         vi <- factors[,1]==levels(fac.v1)[i]
         vj <- factors[,2]==levels(fac.v2)[j]
       # Mean
         meanfac <- rbind(meanfac, c("mean", levels(fac.v1)[i], levels(fac.v2)[j]) )
         meandata <- rbind(meandata, apply(as.matrix(data[vi&vj,]),2,mean) )
       # Median
         meanfac <- rbind(meanfac, c("median", levels(fac.v1)[i], levels(fac.v2)[j]) )
         meandata <- rbind(meandata, apply(as.matrix(data[vi&vj,]),2,median) )
       # Max
         meanfac <- rbind(meanfac, c("max", levels(fac.v1)[i], levels(fac.v2)[j]) )
         meandata <- rbind(meandata, apply(as.matrix(data[vi&vj,]),2,max) )
       # Min
         meanfac <- rbind(meanfac, c("min", levels(fac.v1)[i], levels(fac.v2)[j]) )
         meandata <- rbind(meandata, apply(as.matrix(data[vi&vj,]),2,min) )
      }
   }
   list(data=meandata, factors=meanfac)
}

PlotAnova2 <- function(data, fac1, fac2, nbcol=5)
{
   data1 <- data
   if (sortbyname && (dim(data1)[2])>1) {
        data1 <- data1[,order(colnames(data1))]
   }   
   selfac<-factors
   
   # check if balanced
   if (balanced==0) {
       balanced_data <- balance_data(data1, factors[,-1])
       data1 <- balanced_data$data
       selfac <- balanced_data$factors
   }
   data1[is.na(data1)] <- 0
   data1[abs(data1)==Inf] <- 0   

   # Build the data frame for ggplot
   selfac <- selfac[, c(fac1,fac2)]
   data2 <- cbind(selfac, data1*1)
   data2 <- as.data.frame(data2, stringsAsFactors=FALSE)
   colnames(data2)[1:2] <- c('factor1', 'factor2' )
   data2$id <- 1:nrow(data2)
   dfmat <- melt(data2, id.vars=c("id", "factor1", "factor2") )
   dfmat <- dfmat[ order(dfmat$factor2), ]
   dfmat$value <- as.numeric(dfmat$value)

   # Construct the'group' column so that each point belonging to 
   # the same line to be drawn is linked with the same group identifier.
   nx <- dim(data1)[2]
   n1 <- length(levels(as.factor(selfac[,1])))
   n2 <- length(levels(as.factor(selfac[,2])))
   nc <- dim(selfac)[1]/(n1*n2)
   V <- NULL
   for(k in 1:nx) {
      o <- 0; if (! is.null(V) ) o <- max(V)
     for( i in 1:n2) V <- c( V, rep( ((i-1)*nc+1+o):(i*nc+o), n1) )
   }   
   dfmat$group <- V

   # Build the ggplot object
   g1 <- ggplot(dfmat, aes(x=factor1, y=value, group=group, color=factor2)) +
               geom_line(aes(color=factor2)) +  geom_point() +  
               scale_y_continuous(name="", labels=waiver()) +
               scale_colour_manual(values = fac.colors[[fac2]], aesthetics="colour") + 
               facet_wrap(vars(variable), scales = "free_y", ncol=NBCOL) + 
               labs(x=colFacteur[fac1], y="", colour = colFacteur[fac2]) + theme_light() +
               theme( panel.grid.major = element_blank(), panel.grid.minor = element_blank(),
                      strip.text.x = element_text(size=FSIZE, color="black",face="bold.italic") )
   g1
}

# check if balanced
res <- table (fac.v1, fac.v2);
res.mean <- apply(res, 2, mean);
all.res <- res/res.mean;
balanced<-ifelse(sum(all.res != 1) > 0, 0, 1)
if (balanced==0) {
    cat("Warning: Experiment design is not balanced!\n");
}

X <- dataInMat[,-1]

if (assoc1==1 && dim(association)[1]>1) {
    cat('Merge Variables in the same Cluster\n')
    X <- get_Clusters(X, MAGGLO)
}

# perform between-subjects anova
aov.between <- function(x) {
   #unlist(summary(aov(x ~ factors[,fac1]*factors[,fac2])), use.names=F)[c(5,6,7,8, 17,18,19)];
   unlist(summary(aov(x ~ factors[,fac1]*factors[,fac2])), use.names=F)[c(1,2,3, 5,6,7,8, 13,14,15, 17,18,19)];
}

cat('Two way ANOVA (F1&F2)\n')
aov.mat<-t(apply(X, 2, aov.between));

#SumSq <- aov.mat[,1:4]
#aov.mat <- aov.mat[,5:7]

F.mat = aov.mat[,c(1,8,2,9,3,10)]
SumSq <- aov.mat[,4:7]
aov.mat <- aov.mat[,11:13]

Facnames <- colnames(factors[-1])

# P-values
if(TCORR != "none") {
   aov.mat <- cbind (p.adjust(aov.mat[,1], TCORR),
                     p.adjust(aov.mat[,2], TCORR),
                     p.adjust(aov.mat[,3], TCORR));
}
ord.inx <- order(aov.mat[,3], aov.mat[,1], aov.mat[,2], decreasing = FALSE);
aov.mat <- aov.mat[ord.inx, ,drop=F];
colnames(aov.mat) <- c(Facnames,"Interaction")

# F-values
F.mat <- F.mat[ord.inx, ,drop=F];
colnames(F.mat) <- c('Df1', Facnames[1], 'Df2', Facnames[2], 'Df3', 'Interaction')

# Explained Variance
SumSq <- SumSq[ord.inx, ,drop=F];
SumSq2 <- cbind(SumSq, apply(SumSq,1, sum))
R2.mat <- t(apply(SumSq2, 1, function(v){ v[1:3]/v[5] }))
colnames(R2.mat) <- c(Facnames,"Interaction")

# Write Tow-way ANOVA results on file

OUTFILE <- "anova2_pvalues.txt"
saveMat(aov.mat,OUTFILE)
handsontable(OUTFILE)

OUTFILE <- "anova2_Fvalues.txt"
saveMat(F.mat,OUTFILE)
handsontable(OUTFILE)

OUTFILE <- "anova2_ExplVar.txt"
saveMat(R2.mat,OUTFILE)
handsontable(OUTFILE)

#-------------------
# Graphics
#-------------------

GDD(file = "ExplVar_Distrib", type = "svg")
  layout(matrix(1:3, 1, 3,byrow = TRUE))
  par(mar=c(5, 8, 4, 2) + 0.1)
  V1 <- as.numeric(R2.mat[,1])
  h <- hist(V1, main=Facnames[1], xlab="Expl. Var.", cex.main=2, cex.lab=2, cex.axis=2, col="lightsteelblue")
  abline(v = mean(V1), col="red")
  V2 <- as.numeric(R2.mat[,2])
  h <- hist(V2, main=Facnames[2], xlab="Expl. Var.", cex.main=2, cex.lab=2, cex.axis=2, col="lightsteelblue")
  abline(v = mean(V2), col="red")
  V3 <- as.numeric(R2.mat[,3])
  h <- hist(V3, main="Interaction", xlab="Expl. Var.", cex.main=2, cex.lab=2, cex.axis=2, col="lightsteelblue")
  abline(v = mean(V3), col="red")
GDD.off()


# Compute the Venn Diagram
sig.fac1 <-(aov.mat[,1] <= PVAL);
sig.fac2 <-(aov.mat[,2] <= PVAL);
sig.intr <-(aov.mat[,3] <= PVAL);
all.match <- cbind(sig.fac1, sig.fac2, sig.intr);
colnames(all.match) <- colnames(aov.mat)

vennC <- vennCounts(all.match);

OUTIMG <- "anova2_VennDiag";
GDD(file = OUTIMG, type = "png", width = gWIDTH, height = gHEIGHT)
vennDiagram(vennC, include = "both", names = colnames(all.match), cex = 1, counts.col = "red", circle.col=c("red", "blue", "green"))
mtext("Summary of Two-way ANOVA Results", NORTH<-3, line=0.25, cex=1.5);
GDD.off()

#----
# Plot curves for the most significant variables

# Factor1 vs Factor2
cfac<-1
aov.mat1<-aov.mat[order(aov.mat[,cfac]),]
aov.sel <- aov.mat1[as.numeric(aov.mat1[,cfac])<PVAL,cfac]
nbrep<-length(aov.sel)
if (nbrep>NMAX) { nv=NMAX } else { nv=nbrep }
if (nv>0) {
   metdata <- X[,rownames(aov.mat1)[c(1:nv)]]
   colnames(metdata) <- rownames(aov.mat1)[c(1:nv)]
   nbcol <- 5
   nbrow <- round(nv/nbcol)+1
   gHEIGHT2 <- max(gHEIGHT*round(nbrow/4,1),gHEIGHT/2)
   g1 <- PlotAnova2(metdata, fac1,fac2, nbcol=nbcol)
         # ggtitle(paste0(colFacteur[fac1]," vs ",colFacteur[fac2]))
   ggsave_plotly("anova2_Fac1.html",g1, width = 1.2*gWIDTH, height = gHEIGHT2, xlegendShift=TRUE)
}

# Factor2 vs Factor1
cfac<-2
aov.mat2<-aov.mat[ order(aov.mat[,cfac]), ]
aov.sel <- aov.mat2[ as.numeric(aov.mat2[,cfac])<PVAL, cfac ]
nbrep<-length(aov.sel)
if (nbrep>NMAX) { nv=NMAX } else { nv=nbrep }
if (nv>0) {
   metdata <- X[, rownames(aov.mat2)[c(1:nv)]]
   colnames(metdata) <- rownames(aov.mat2)[c(1:nv)]
   nbcol <- 5
   nbrow <- round(nv/nbcol)+1
   gHEIGHT2 <- max(gHEIGHT*round(nbrow/4,1),gHEIGHT/2)
   g1 <- PlotAnova2(metdata, fac2,fac1, nbcol=nbcol)
         # ggtitle(paste0(colFacteur[fac2]," vs ",colFacteur[fac1]))
   ggsave_plotly("anova2_Fac2.html",g1, width = 1.2*gWIDTH, height = gHEIGHT2, xlegendShift=TRUE)
}

# Interaction
cfac<-3
aov.mat3<-aov.mat[ order(aov.mat[,cfac]), ]
aov.sel <- aov.mat[as.numeric(aov.mat[,cfac])<PVAL,cfac]
nbrep<-length(aov.sel)
if (nbrep>NMAX) { nv=NMAX } else { nv=nbrep }
if (nv>0) {
   metdata <- X[,rownames(aov.mat3)[c(1:nv)]]
   colnames(metdata) <- rownames(aov.mat3)[c(1:nv)]
   nbcol <- 5
   nbrow <- round(nv/nbcol)+1
   gHEIGHT2 <- max(gHEIGHT*round(nbrow/4,1),gHEIGHT/2)
   g1 <- PlotAnova2(metdata, fac1,fac2)
         # ggtitle(paste0("Interaction: ",colFacteur[fac1]," vs ",colFacteur[fac2]))
   g2 <- PlotAnova2(metdata, fac2,fac1)
         # ggtitle(paste0("Interaction: ",colFacteur[fac2]," vs ",colFacteur[fac1]))
   ggsave_plotly("anova2_Inter_1.html",g1, width = 1.2*gWIDTH, height = gHEIGHT2, xlegendShift=TRUE)
   ggsave_plotly("anova2_Inter_2.html",g2, width = 1.2*gWIDTH, height = gHEIGHT2, xlegendShift=TRUE)
}
