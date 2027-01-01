########################################################################################
## WHISKER BOX
########################################################################################
## Aim: Analysis of variance for one variable and for one or two factors
##      Plot a whisker box 
## Settings:
## 		- LAUNCH: boolean (if LAUNCH=0 the treatment is not done)
##
## Dependency: package "reshape"
## Version 1.0 - Oct 2010 - CC DJ CBiB
########################################################################################

if (LAUNCH==0) {
   print("NOWHISKER");
   quit();
}

if (! exists("facet"))     facet<-0
if (! exists("superpose")) superpose<-0

boxplot1 <- function(data,parval,F1) {
   V <- as.numeric(data[, parval])
   facname <- colFacteur[F1]

   df <- data.frame(group=as.factor(factors[,F1]), values=V)   
   g <- ggplot(aes(y = values, x = group, colour  = group), data = df) +
        geom_boxplot(aes(fill=group), outlier.colour = "red", outlier.shape = 1, colour="black") +
        labs(x=facname, y="Intensity", title=parval) +
        theme_light() + theme(plot.title=element_text(size=18, lineheight=.8, face="bold"), legend.text=element_blank())
   g
}

boxplot2 <- function(data,parval,F1,F2) {
   V <- as.numeric(data[, parval])
   facname1 <- colFacteur[F1]
   facname2 <- colFacteur[F2]

   # define outlier function, beyound 5 and 95% percentiles
   o <- function(x) {
     subset(x, x < quantile(x,probs=c(0.05))[1] | quantile(x,probs=c(0.95))[1] < x)
   }

   df <- data.frame(factor1=as.factor(factors[,F1]), factor2=as.factor(factors[,F2]), values=V)
   
   g <- ggplot(aes(y = values, x = factor1, colour  = factor2), data = df) + geom_boxplot() +
        stat_summary(fun.y=o, geom='point', aes(colour=factor2)) + 
        stat_summary (fun.y = mean, geom="line", size=2, mapping = aes (group = factor2)) +
        scale_colour_manual(values = fac.colors[[F2]]) +
        labs(x=facname1, y="Intensity", title=parval, color = "") + theme_light() + 
        theme(plot.title=element_text(size=18, lineheight=.8, face="bold"))
   g
}


whisker.calc1 <-function(OUTIMG, data, parval, fac, tcorr='fdr', ptype=0)
{
   sink(sprintf("%s.txt",OUTIMG))
   print(paste("Variable :",parval))

   V <- as.numeric(data[, parval])
   print(summary(V)); cat("\n\n");

   ind.aov <- aov(V~ factors[,fac])
   print(summary(ind.aov))

   T <- TukeyHSD(ind.aov)
   print(T)

   parsummary <- NULL
   faclevels <- levels(as.factor(factors[,fac]))
   nlev <- length(faclevels)
   for( i in 1:nlev ) {
     vals <- as.numeric(data[ factors[,fac]==faclevels[i], parval])
     parsummary <- rbind(parsummary, c(faclevels[i],min(vals),max(vals),median(vals), mean(vals),sd(vals)))
   }
   colnames(parsummary) <- c(colnames(factors)[fac],"min","max","median","mean","SD")
   print(parsummary)
   sink()
}


whisker.calc2 <- function(OUTIMG, data, parval, tcorr='fdr', ptype=0)
{
   sink(sprintf("%s.txt",OUTIMG))
   print(paste("Variable :",parval))

   V <- as.numeric(data[, parval])
   print(summary(V)); cat("\n\n");
   
   parsummary <- NULL
   faclevels <- levels(as.factor(factors[,fac1]))
   nlev <- length(faclevels)
   for( i in 1:nlev ) {
     vals <- as.numeric(data[ factors[,fac1]==faclevels[i], parval])
     parsummary <- rbind(parsummary, c(faclevels[i],min(vals),max(vals),median(vals), mean(vals),sd(vals)))
   }
   colnames(parsummary) <- c(colnames(factors)[fac1],"min","max","median","mean","SD")
   print(parsummary); cat("\n\n");

   parsummary <- NULL
   faclevels <- levels(as.factor(factors[,fac2]))
   nlev <- length(faclevels)
   for( i in 1:nlev ) {
     vals <- as.numeric(data[ factors[,fac2]==faclevels[i], parval])
     parsummary <- rbind(parsummary, c(faclevels[i],min(vals),max(vals),median(vals), mean(vals),sd(vals)))
   }
   colnames(parsummary) <- c(colnames(factors)[fac2],"min","max","median","mean","SD")
   print(parsummary); cat("\n\n");

   ind.aov<-aov(V ~ factors[,fac1]*factors[,fac2] + factors[,fac1]:factors[,fac2], na.action=na.omit)
   T <- TukeyHSD(ind.aov)
   print(T)
   sink()
}

gWIDTH <- 800
gHEIGHT <- 600

opar <- par()
par(fig=c(0, 1, 0, 1))
par(ps=6)
par(cex=1)

suppressMessages(require(reshape))
colFacteur<-colnames(dataInFact)
factors <- dataInFact

# Primary variables after normalization ...
X <- dataInMat

# Get Data before Normalization if variable is a primary one (i.e. not a cluster)
cat('Get Data before Normalization\n')
dataInMat <- read.delim(paste0(dirname(getwd()),'/p4/data4.',SEPEXT), as.is=TRUE, dec='.', sep=SEPCHAR, comment.char="#")

# Primary variables before normalization ...
matrix <- dataInMat

# If Clusters
if (TYPEVAR==1 && (dim(association)[1]>1) ) {
    cat('Merge Variables in the same Cluster\n')
    X <- get_Clusters(X, MAGGLO)
    matrix <- get_Clusters(matrix, MAGGLO)
}

if (length(colFacteur)<3) {
   TFAC=1
}

whisker1 <- function(parval, fac) {
    cat(PARVAL,':',sprintf('one way WHISKER PLOT (F%d)',fac-1),"\n")
    OUTIMG <- sprintf("whiskerF%d_%s",fac-1,parval)
    whisker.calc1(OUTIMG, X,parval,fac)
    ggsave_plotly(sprintf("%s.html",OUTIMG), boxplot1(matrix,parval,fac))
}

whisker2 <- function(parval) {
    cat(parval,':Two way WHISKER PLOT (F1&F2)\n')
    OUTIMG <- sprintf("whiskerF1F2_%s",parval)
    whisker.calc2(OUTIMG, X,parval)
    g1 <- boxplot2(matrix,parval,fac1,fac2)
    g2 <- boxplot2(matrix,parval,fac2,fac1)
    #GDD(OUTIMG, type="svg"); grid.arrange(g1, g2, nrow = 1); GDD.off()
    ggsave_plotly_panel(sprintf("%s.html",OUTIMG), g1, g2)
}

if (is.null(colnames(factors)))
    TFAC=1

vec <- as.vector(simplify2array(strsplit(PARVAL,",")))
for (i in 1:length(vec)) {
   parval <- vec[i]
   
   if (TFAC==1  || NBFAC==1) { whisker1(parval, fac1); next; }
   
   if (NBFAC==1) next;

   if (TFAC==2) { whisker1(parval, fac2); next; }

   if (TFAC==0) { whisker2(parval); }
}
