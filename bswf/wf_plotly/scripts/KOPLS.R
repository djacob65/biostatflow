## KOPLS.R ##
if (LAUNCH==0) {
   print("NO KOPLS");
   quit();
}
#######################################################################################
## KOPLS
#######################################################################################
## Aim: Kernel-based Orthogonal Projections to Latent Structures
##
##
## Dependency: ade4, kopls
## Version 1.0 - mars 2012 - CC Daniel Jacob
########################################################################################

suppressMessages(library(foreach))
suppressMessages(library(doParallel))
suppressMessages(library(kopls))

## VIP returns all VIP values for all variables and all number of components,
## as a ncomp x nvars matrix.
VIP2 <- function(model) {
    SS <- c(model$Cp)^2 * colSums(model$scores^2)
    Wnorm2 <- colSums(model$loadings^2)
    SSW <- sweep(model$loadings^2, 2, SS / Wnorm2, "*")
    sqrt(nrow(SSW) * apply(SSW, 1, cumsum) / cumsum(SS))
}

DA_values <- function (Y,i) {
  C <- NULL
  N <- length(levels(as.factor(Y[,i])))
  C <- cbind(C,as.vector(levels(as.factor(Y[,i]))))
  if (N>2) {
     V <- as.matrix(c(1:N))
     C <- cbind(C,V - as.matrix(rep(1,N))%*%t(as.matrix(apply(V,2,mean))))
  } else {
     V <- as.matrix(c(0:1))
     C <- cbind(C,V)
  }
  A <- lapply(Y[,i],function(x) C[C[,1] %in% x,2] )
  as.vector(as.numeric(A))
}


##############  Orthogonal Projection on Latent Structure  ##############


# Inputs : X, Yn, f
OPLSDA <- function(f) {

   savePID()

   # Y (factor f)
   Nf <- length(levels(as.factor(Yn[,f])))
   Yf<- as.matrix(Yn[,f])
   colnames(Yf) <- colnames(Yn)[f]
   if (f==1) { groups <- fac.v1 } else { groups <- fac.v2 }

   # Create Linear Kernel
   if (TKERNEL=="linear") K <- X%*%t(X)
   
   # Create Gaussian Kernel
   if (TKERNEL=="gaussian") K <- koplsKernel(X,NA,'g',SIGMA)
   
   # Model Building - Find optimal number of Y-orthogonal components using cross-validation 
   NOX <- round(dim(X)[2]/2,0) # dim(Yn)[1]
   if (fncomp) NOX=min(uncomp,dim(X)[2])
   modelType <- ifelse(Nf==2, 'da', 're')
   modelCV <-koplsCV(K,Yf,1, NOX, nrcv=NFOLD, cvType=CVMETH, preProcK='mc', preProcY='mc', modelType=modelType) 

   Q2Ycv<-as.matrix(modelCV$cv$Q2Yhat)
   MAXortho <- order(as.vector(as.numeric(Q2Ycv[,1])),decreasing=T)[1]
   Northo <- MAXortho

   # Force N-ortho
   if (fncomp) Northo=uncomp

   model <- modelCV$koplsModel
   Tp <-  as.matrix(model$Tp[[Northo]])
   colnames(Tp)<-"tpM,1"

   # Loadings : P <- t(X)*Tp
   P <- t(X)%*%Tp
   colnames(P)<-"tp,1"

   model$scores <- Tp
   model$loadings <- P
   Xm <- Tp%*%t(P)

   Tpo1 <-  cbind(Tp[,1],model$To[,1])
   colnames(Tpo1)<-c("tp,1","to,1")
   rownames(Tpo1) <- rownames(X)
   To <- cbind(model$To[,1],model$To[,2])
   colnames(To)<-c("to,1","to,2")

   Po <- t(X)%*%Tpo1
   colnames(Po)<-c("tp,1","to,1")

   # Correlations
   p<-dim(X)[2]
   R2XY <- sum(cor(Yf,X)^2)/p
   R2to1X <- sum(cor(model$To[,1],X)^2)/p
   R2to2X <- sum(cor(model$To[,2],X)^2)/p
   R2XmY <- sum(cor(Yf,Xm)^2)/p
   R2V <- rbind(R2XY,R2to1X,R2to2X,R2XmY)
   rownames(R2V) <- c('R2 X,Y','R2 X,to1','R2 X,to2','R2 Xm,Y')
   
   # Q2Y
   NCOMP<-min( round(1.5*max(Northo,MAXortho)), length(Q2Ycv))
   Q2Y <- as.vector(c(1:NCOMP))
   Q2Y <- cbind(Q2Y, 100.0*as.numeric(Q2Ycv[1:NCOMP]))

   #VIP
   NVIP=20
   vip <- as.matrix(VIP2(model))
   V <- rownames(vip)
   if ((assoc1) && (dim(association)[1]>1)) {
       V[V %in% association[,1]] <- association[association[,1] %in% V,2]
       VIP <- data.frame( variables=rownames(vip), association=V, scores=vip )
   } else {
       VIP <- data.frame( variables=rownames(vip), scores=vip )
   }
   VIP <- VIP[order(VIP$scores, decreasing =T), ]
   VIP <- VIP[VIP$score>=1, ]

   # Model and predict (cross-validation not performed) 
   for (n in 1:10) {
      i <- 1
      samp <- sample(1:3, nrow(matrix), replace = TRUE) # Creation of a list of the same size as X
      test <- which(samp == i) # Search which column in samp has a value of 1
      train <- setdiff(1:nrow(matrix), test) # Keeping the column that are not in test
      Xtest <- matrix[test, ]
      Xtrain <- matrix[train, ]
      
      Ktr <- Xtrain%*%t(Xtrain)
      Ytr <- as.matrix(Yf[train])
      rownames(Ytr) <- rownames(X)[train]
      
      ## Construct kernels
      KteTr <- Xtest%*%t(Xtrain)
      KteTe <- Xtest%*%t(Xtest)
      Yte <- as.matrix(Yf[test])
      rownames(Yte) <- rownames(X)[test]
      
      ## Model
      modtr<-koplsModel(Ktr,Ytr,1,Northo,'mc','mc');
      
      ## Predict
      modPred<-koplsPredict(KteTr,KteTe,Ktr,modtr,rescaleY=TRUE)
      R2pred<-cor(modPred$Yhat,Yte)
      if (!is.na(R2pred[1])) break;
   }

   # NLOOP : Permutation Test
   R2.perm <- R2pred[1]
   if (is.na(R2.perm)) NLOOP <-0
   if( NLOOP>0) {
      R2.perm <- rbind(R2.perm, foreach(i=1:NLOOP, .combine=rbind) %dopar% {
         Ys<-as.matrix(sample(Yf))
         Ytr <- as.matrix(Ys[train])
         rownames(Ytr) <- rownames(X)[train]
         Yte <- as.matrix(Ys[test])
         rownames(Yte) <- rownames(X)[test]

         ## Model
         modtr<-koplsModel(Ktr,Ytr,1,Northo,'mc','mc');
         ## Predict
         modPred<-koplsPredict(KteTr,KteTe,Ktr,modtr,rescaleY=TRUE)

         vcor <- cor(modPred$Yhat,Yte)
         vcor[1]
      })
      R2.perm <- as.vector(R2.perm)
   }

#--- Panel 0 ---
#   par(ps=2*LS)
#   OUTIMG <- sprintf("F%d_OPLS-DA_Stats",f);
#   GDD(file = OUTIMG, type = IMGTYPE, width = gWIDTH, height = gHEIGHT)
#      koplsPlotCVDiagnostics(modelCV)
#      title("Statistics from K-OPLS cross-validation of original data") 
#   GDD.off()

#--- Panel 1 ---
   label<-sprintf("Score Plot (Q2 = %4.3f, Expl. Var. tp1 = %5.1f%%)", round(Q2Y[Northo,2],3)/100, 100*round(model$R2X[1],3))
   g1 <- ggplot.scores(Tpo1,1,2, groups=groups, EV=NULL, main=label, 
                       gcolfac=f+1, glabels=glabels, psize=psize, gcontour=gcontour, params=list(cellipse=cellipse) )
   g2 <- ggplot.loadings(Po,1,2, main="Loadings Plot", gcontour=clcontour, fsize=fsize)
   ggsave_plotly_panel(sprintf("F%d_OPLS_DA",f), g1, g2)

#--- Panel 2 ---
   par(ps=2*LS)
   OUTIMG <- sprintf("F%d_OPLS_Prediction",f);
   GDD(file = OUTIMG, type = IMGTYPE, width = gWIDTH, height = gHEIGHT)

     # Q2
     plot(Q2Y,col="red",type="b",xlab="Number of PLS Components",ylab="Prediction Accuracy",
          main=sprintf("Ncomp=%d, Q2Y=%f",Northo,Q2Y[Northo,2]/100))
     abline(v=MAXortho,col="green")
     abline(v=Northo,col="cyan")

   GDD.off()

#--- Panel 3 ---
   OUTIMG <- sprintf("F%d_PermutationTest",f);
   GDD(file = OUTIMG, type = IMGTYPE, width = gWIDTH, height = gHEIGHT)

     # Permutation Test
     pval <- NULL
     if( NLOOP>0) {
        kmin <- ifelse(sum(R2.perm<0)>0, 1.05 ,0.93)
        limX <- range(R2.perm)*c(kmin, 1.05);
        pval <- pnorm(R2.perm[1], mean(R2.perm), sd(R2.perm), lower.tail=F)
        hst <- hist(R2.perm[-1], breaks=10, freq=T, cex=1.0, xlim = limX, xaxt="n", bty="l",
                    ylab="Frequency", xlab="R2 predictive", col="gray",
                    main=paste0(colnames(Yn)[f], ' - P-value=',format(pval,width=8,digits=4)) );
        ticks <- heckbert(limX[1], limX[2], 8);
        axis(1, at=ticks);
        # add the indicator using original label
        h <- max(hst$counts);
        arrows(R2.perm[1], h/5, R2.perm[1], 0, col="red", lwd=2);
        text(R2.perm[1], h/3, sprintf("Original \ndata \n p-value = %s \n",format(pval,width=8,digits=4)));
     }

   GDD.off()

   OUTTXT <- sprintf("F%d_OPLS_VIP.txt",f);
   write.table(VIP, file=OUTTXT, sep="\t", row.names=FALSE, col.names=TRUE)
   handsontable(OUTTXT)

   opls_scores <- cbind( factors[,-1], Tpo1, To[,2] )
   colnames(opls_scores) <- c( colnames(factors)[-1], 'tp1','to1', 'to2')
   rownames(opls_scores) <- dataInMat[,1]
   OUTFILE <- sprintf("F%d_OPLS_scores.txt",f);
   saveMat(opls_scores, OUTFILE)
   handsontable(OUTFILE)

   opls_loadings <- cbind( Po )
   colnames(opls_loadings) <- c( 'tp1','to1')
   OUTFILE <- sprintf("F%d_OPLS_loadings.txt",f);
   saveMat(opls_loadings, OUTFILE)
   handsontable(OUTFILE)

   opls_ev <- cbind( as.numeric(model$R2X), as.numeric(model$R2XO), as.numeric(model$R2XC) )
   colnames(opls_ev) <- c( 'R2X','R2XO', 'R2XC')
   OUTFILE <- sprintf("F%d_OPLS_EV.txt",f);
   write.table(opls_ev,OUTFILE, row.names=F, col.names=T, na="", quote=FALSE, sep="\t")
   handsontable(OUTFILE)

#--- Model ---
   OUTTXT <- sprintf("F%d_OPLS_model.txt",f);
   sink(OUTTXT)
   print("Q2Y: Q-square result per 'Y'-variable for all 'Y'-orthogonal components.");
       print(Q2Y); cat("\n"); cat("\n")
   print("R2Y: Explained variation of 'Y'");
       print(model$R2Y); cat("\n"); cat("\n")
   print("Total sums of squares in 'Y'.");
       print(model$sstot_Y); cat("\n"); cat("\n")
   print("Cp: 'Y' loading matrix");
       print(model$Cp); cat("\n"); cat("\n")
   print("R2X: Cumulative explained variation for all model components");
       print(model$R2X); cat("\n"); cat("\n")
   print("R2XO: Cumulative explained variation for 'Y'-orthogonal model components.");
       print(model$R2XO); cat("\n"); cat("\n")
   print("R2XC: Explained variation for predictive model components after addition of 'Y'-orthogonal model components");
       print(model$R2XC); cat("\n"); cat("\n")
   print("Explained variations");; cat("\n")
       print(R2V); cat("\n"); cat("\n")
   if( NLOOP>0) {
       print("Validation");; cat("\n")
       print(round(R2.perm,8)); cat("\n"); cat("\n")
       cat("Original data:  p-value = ",pval,"\n");
   }
   sink()

}

registerDoParallel(cores=NCPU)

X <- matrix
Y <- as.matrix(dataInFact[,-1])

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


NF<-dim(Y)[2]
Yn<-NULL

if (length(levels(as.factor(factors[,fac1])))>1) {
   Yn <-cbind(Yn,DA_values(Y,1))
} else {
   Yn <-cbind(Yn,rep( 1, dim(Y)[1] ))
}
if (length(levels(as.factor(factors[,fac2])))>1) {
   Yn <-cbind(Yn,DA_values(Y,2))
} else {
   Yn <-cbind(Yn,rep( 1, dim(Y)[1] ))
}
colnames(Yn) <- colFacteur[c(2,3)]

# Depending on Factor selection
if ( length(levels(fac.v2))>1 || length(levels(fac.v1))>1 ) {
   colnames(factors) <- colFacteur
   if (is.null(colnames(factors)))
      TFAC=1
   
   if (TFAC==1 || NBFAC==1) OPLSDA(1);

   if (TFAC==2 && NBFAC==2) OPLSDA(2);
   
   if (TFAC==0 && NBFAC==2)
      pit <- foreach(i=1:NBFAC) %dopar% {  OPLSDA(i); }
}
