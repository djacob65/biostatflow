## OSC.R ##
if (LAUNCH==0) {
   print("NO OSC");
   quit();
}
#######################################################################################
## OSC-PLS
#######################################################################################
## Aim: Orthogonal Signal Correction before Projections to Latent Structures
##
## Dependency: ade4, pls
## Version 1.0 - mars 2012 - CC Daniel Jacob
########################################################################################

suppressMessages(library(foreach))
suppressMessages(library(doParallel))
registerDoParallel(cores=Sys.getenv('NUMBER_OF_PROCESSORS'))
suppressMessages(library(pls))

NVIP <- 20

## VIP returns all VIP values for all variables and all number of components,
## as a ncomp x nvars matrix. based on http://mevik.net/work/software/VIP.R 
VIP <- function(model) {
    SS <- c(model$Yloadings)^2 * colSums(model$scores^2)
    Wnorm2 <- colSums(model$loading.weights^2)
    SSW <- sweep(model$loading.weights^2, 2, SS / Wnorm2, "*")
    sqrt(nrow(SSW) * apply(SSW, 1, cumsum) / cumsum(SS))
}
VIP2 <- function(model) {
    SS <- c(model$Cp)^2 * colSums(model$scores^2)
    Wnorm2 <- colSums(model$loadings^2)
    SSW <- sweep(model$loadings^2, 2, SS / Wnorm2, "*")
    sqrt(nrow(SSW) * apply(SSW, 1, cumsum) / cumsum(SS))
}

PLS <- function(Xt,X,Yn,f,ncomp,t.ortho=NULL,fcor=TRUE) {
 # Y (factor f)
   Nf <- length(levels(as.factor(Yn[,f])))
   Yf<- as.matrix(Yn[,f])
   colnames(Yf) <- colnames(Yn)[f]
   data <- data.frame(cbind(X,Y=Yn[,f]))
 # PLS model
   if (METH=="CV") {
      mod.pls <- plsr(Y ~ . , data = data, ncomp = ncomp, validation = METH, segments=NFOLD)
   } else {
      mod.pls <- plsr(Y ~ . , data = data, ncomp = ncomp, validation = METH)
   }
   EV <- attr(scores(mod.pls),"explvar")
   X.pls <- mod.pls$scores%*%t(mod.pls$loadings)
   PRESS <- mod.pls$validation$PRESS
   Yp0 <- mod.pls$fitted.values[ , , ncomp]
   SS <- t(Yf)%*%Yp0
   Q2 <- 1 - PRESS[ncomp]/SS
   R2<-NULL

   if (fcor==TRUE) {
    # Correlations
      NOX <- dim(Yn)[1]
      p<-dim(X)[2]
      R2YhatX  <- sum(cor(Yp0,Xt)^2)/p
      R2Yt1    <- cor(Yf,mod.pls$scores[,1])^2
      R2Yt2    <- cor(Yf,mod.pls$scores[,2])^2
      R2YXm    <- sum(cor(Yf,X.pls)^2)/p
      R2ToX    <- ifelse(is.null(t.ortho),'',sum(cor(t.ortho,Xt)^2)/p)
      R2t1X    <- sum(cor(mod.pls$scores[,1],Xt)^2)/p
      R2t2X    <- sum(cor(mod.pls$scores[,2],Xt)^2)/p
      R2t1Xm   <- sum(cor(mod.pls$scores[,1],X.pls)^2)/p
      R2t2Xm   <- sum(cor(mod.pls$scores[,2],X.pls)^2)/p
      #R2 <-  as.matrix(as.numeric(c(R2YhatX, R2YXm, R2ToX, R2t1X, R2t2X, R2t1Xm, R2t2Xm, R2Yt1, R2Yt2 )))
      R2 <-  as.matrix(as.numeric(c(R2YhatX, R2Yt1, R2Yt2 )))
   }

   list(
        model=mod.pls,
        EV=EV,
        R2=R2,
        Q2=Q2
   )
}

OSC <- function(mod.pls,X) {
   ww <- mod.pls$loading.weights[,1]
   pp <- mod.pls$loadings[,1]
   w <- pp - crossprod(ww, pp)/crossprod(ww) * ww
   T <- X %*% w
   P <- crossprod(X, T) / c(crossprod(T))
   Z <- X - tcrossprod(T, P)
   list(T=T,P=P,Z=Z)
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

# Inputs : X, Yn, f, ncomp
OSCPLS <- function(f) {

   savePID()

   # Y (factor f)
   Nf <- length(levels(as.factor(Yn[,f])))
   Yf<- as.matrix(Yn[,f])
   colnames(Yf) <- colnames(Yn)[f]
   data <- data.frame(cbind(X,Y=Yn[,f]))
   ncomp0 <- min(dim(data))-1
   if (f==1) { groups <- fac.v1 } else { groups <- fac.v2 }

# find optimal number of components
   if (fncomp==0) {
      data.pls0 <- plsr(Y ~ . , data = data, ncomp = ncomp0, validation = METH)
      PRESS <- data.pls0$validation$PRESS
      Yp <- data.pls0$validation$pred
   
# Criterion : Include the nth component, if PRESS[n]/RSS[n-1]<0.9 (Wold et al, CILS 2001)
#     for (ncomp in 1:ncomp0)
#        if ((PRESS[ncomp+1]/sum(apply(cbind(Yf,as.matrix(Yp[,,ncomp])),1, function(x) (x[1]-x[2])* (x[1]-x[2]))))>0.9) break;

# Criterion : Include the nth component, if PRESS[n-1] < PRESS[n] 
#   for(ncomp in 2:ncomp0) { if(PRESS[ncomp+1]>PRESS[ncomp]) break; }

# Criterion : optimal number of components is given for the lowest PRESS[n]/(N - n  - 1) (Wold et al, CILS 2001)
      V<-1; ncomp<-1; for (i in 1:dim(PRESS)[2]) if (PRESS[i]/(NOX-i-1)<V) { V<-PRESS[i]/(NOX-i-1); ncomp<-i; }

# number of components is at minimum equal to 2
      ncomp <- max(ncomp,2)
      
   } else {
      # Force number of components
      ncomp=uncomp
   }

# PLS with the optimal number of components
   pls1 <- PLS(X,X,Yn,f,ncomp)

# First OSC-PLS
   osc1 <- OSC(pls1$model,X)
   opls1 <- PLS(X,osc1$Z,Yn,f,ncomp,t.ortho=osc1$T)

# Second OSC-PLS
   osc2 <- OSC(opls1$model,osc1$Z)
   opls2 <- PLS(X,osc2$Z,Yn,f,ncomp,t.ortho=osc2$T)


# Correlations
   R2V <- NULL

   R2V <- cbind( pls1$R2, opls1$R2, opls2$R2 )
   colnames(R2V) <- c('PLS', 'OSC1', 'OSC2')
   #rownames(R2V) <- c('R2 Yhat,X', 'R2 Y,Xm', 'R2 to,X', 'R2 t1,X', 'R2 t2,X', 'R2 t1,Xm', 'R2 t2,Xm', 'R2 Y,t1', 'R2 Y,t2' )
   rownames(R2V) <- c('R2 Yhat,X', 'R2 Y,t1', 'R2 Y,t2' )

# Explained Variances
   EV <- NULL
   EV <- cbind(as.matrix(pls1$EV),as.matrix(opls1$EV),as.matrix(opls2$EV))
   colnames(EV)<-c("PLS","OSC1","OSC2")

   OUTTXT <- sprintf("F%d_OSC_PLS_EV.txt",f);
   saveMat(100*round(R2V,8), OUTTXT, firstlabel="Variance Type");
   handsontable(OUTTXT)

# VIP
   # -- PLS --
   Cp<-t(Yn[,f])%*%Yn[,f]
   model <- list(Cp=Cp,scores=as.matrix(pls1$model$scores[,1]),loadings=as.matrix(pls1$model$loadings[,1]))
   vip0 <- as.matrix(VIP2(model))
   
   # -- OSC-PLS --
   K <- osc1$Z%*%t(osc1$Z)
   Cp<-(t(Yn[,f])%*%K)%*%Yn[,f]
   model <- list(Cp=Cp,scores=as.matrix(opls1$model$scores[,1]),loadings=as.matrix(opls1$model$loadings[,1]))
   vip1 <- as.matrix(VIP2(model))

   # -- OSC2-PLS --
   K <- osc2$Z%*%t(osc2$Z)
   Cp<-(t(Yn[,f])%*%K)%*%Yn[,f]
   model <- list(Cp=Cp,scores=as.matrix(opls2$model$scores[,1]),loadings=as.matrix(opls2$model$loadings[,1]))
   vip2 <- as.matrix(VIP2(model))
   
   # -- VIP Output --
   OUTTXT <- sprintf("F%d_OSC_PLS_VIP.txt",f);
   V <- rownames(vip2)
   if ((assoc1) && (dim(association)[1]>1)) {
       V[V %in% association[,1]] <- association[association[,1] %in% V,2]
       VIP <- data.frame( variables=rownames(vip2), association=V, PLS=vip0, OSC1=vip1, OSC2=vip2 )
   } else {
       VIP <- data.frame( variables=rownames(vip2), PLS=vip0, OSC1=vip1, OSC2=vip2 )
   }
   #VIP <- data.frame( variables=rownames(vip2), PLS=vip0, OSC1=vip1, OSC2=vip2 )
   V0 <- VIP[VIP$PLS<1,]
   V1 <- V0[V0$OSC1<1,]
   V2 <- V1[V1$OSC2<1,]
   VIP <- VIP[! as.character(VIP$variables) %in% as.character(V2$variables), ]
   write.table(VIP, file=OUTTXT, sep="\t", row.names=FALSE, col.names=TRUE)
   handsontable(OUTTXT)

# Scores & Loadings
   Tto1 <-  cbind(opls1$model$scores[,1],osc1$T[,1])
   colnames(Tto1)<-c("t1","tosc1")

   Tpo1 <-  cbind(opls1$model$loadings[,1],osc1$P[,1])
   colnames(Tpo1)<-c("p1","posc1")

   Tto2 <-  cbind(opls2$model$scores[,1],osc2$T[,1])
   colnames(Tto2)<-c("t1","tosc2")

   Tpo2 <-  cbind(opls2$model$loadings[,1],osc2$P[,1])
   colnames(Tpo2)<-c("p1","posc2")

   To <-  cbind(osc1$T[,1],osc2$T[,1])
   colnames(To)<-c("tosc1","tosc2")

   rownames(Yf) <- factors[, f+1]
   confusionMatrix <- function(X, model, comp=1) {
      lev <- unique(Yf)
      nl <- length(lev)
      v <- round(X%*%model$coefficients[,,comp],0)
      rownames(v) <- rownames(Yf)      
      M <- NULL; for( i in 1:nl) M <- rbind(M, sapply(1:nl, function(x) { sum(v[which(Yf==lev[i])]==lev[x]) } ))
      rownames(M) <- colnames(M) <-  rownames(lev)
      M
   }

   pls_scores <- cbind( factors[,-1], pls1$model$scores[,c(1,2)], opls1$model$scores[,c(1,2)], opls2$model$scores[,c(1,2)] )
   colnames(pls_scores) <- c( colnames(factors)[-1], 'PLS_comp1','PLS_comp2', 'OSC_PLS_comp1','OSC_PLS_comp2', 'OSC2_PLS_comp1','OSC2_PLS_comp2')
   OUTFILE <- sprintf("F%d_OSC_PLS_scores.txt",f);
   saveMat(pls_scores, OUTFILE)
   handsontable(OUTFILE)

   pls_loadings <- cbind( pls1$model$loadings[,c(1,2)], opls1$model$loadings[,c(1,2)], opls2$model$loadings[,c(1,2)] )
   colnames(pls_loadings) <- c( 'PLS_comp1','PLS_comp2', 'OSC_PLS_comp1','OSC_PLS_comp2', 'OSC2_PLS_comp1','OSC2_PLS_comp2')
   OUTFILE <- sprintf("F%d_OSC_PLS_loadings.txt",f);
   saveMat(pls_loadings, OUTFILE)
   handsontable(OUTFILE)

# Graphics

# PLS
      g1 <- ggplot.scores(pls1$model$scores,1,2, groups=groups, EV=EV[,1], main= sprintf("PLS - Score Plot (Q2 = %4.3f)", round(pls1$Q2,3)),
                          gcolfac=f+1, glabels=glabels, psize=psize, gcontour=gcontour, params=list(cellipse=cellipse) )
      g2 <- ggplot.loadings(pls1$model$loadings,1,2, EV=EV[,1], main="PLS - Loadings Plot", gcontour=clcontour, fsize=fsize)
      ggsave_plotly_panel(sprintf("F%d_PLS",f), g1, g2)

# OSC-PLS
      g1 <- ggplot.scores(opls1$model$scores,1,2, groups=groups, EV=EV[,2], main= sprintf("OSC-PLS - Score Plot (Q2 = %4.3f)", round(opls1$Q2,3)),
                          gcolfac=f+1, glabels=glabels, psize=psize, gcontour=gcontour, params=list(cellipse=cellipse) )
      g2 <- ggplot.loadings(opls1$model$loadings,1,2, EV=EV[,2], main="OSC-PLS - Loadings Plot", gcontour=clcontour, fsize=fsize)
      ggsave_plotly_panel(sprintf("F%d_OSC-PLS",f), g1, g2)

# OSC2-PLS
      g1 <- ggplot.scores(opls2$model$scores,1,2, groups=groups, EV=EV[,3], main= sprintf("OSC2-PLS - Score Plot (Q2 = %4.3f)", round(opls2$Q2,3)),
                          gcolfac=f+1, glabels=glabels, psize=psize, gcontour=gcontour, params=list(cellipse=cellipse) )
      g2 <- ggplot.loadings(opls2$model$loadings,1,2, EV=EV[,3], main="OSC2-PLS - Loadings Plot", gcontour=clcontour, fsize=fsize)
      ggsave_plotly_panel(sprintf("F%d_OSC2-PLS",f), g1, g2)

   par(ps=2*LS)
   flg<-0
   nflg<-0
   if (NBFAC>1) {
      if (f==2) flg<-1
      if (flg==0) nflg<-1
   }
   par(cex=1)
   cexlabel=1.2*(LS-1)/5.0+0.8

# CV Validation
   if (METH =="CV") {
      OUTIMG <- sprintf("F%d_Validation",f)
      cols <- c("blue","red","orange")
      labels <- colnames(EV)
      GDD(file = OUTIMG, type = IMGTYPE, width = gWIDTH, height = gHEIGHT)
          plot(pls1$model, "validation", estimate = METH, ylim = c(0, round(max(RMSEP(pls1$model,estimate = METH)$val),1)),
               main = "Validation", col = cols )
          lines(0:ncomp, c(RMSEP(opls1$model, estimate = METH))$val, col = cols[2], lty = 2)
          lines(0:ncomp, c(RMSEP(opls2$model, estimate = METH))$val, col = cols[3], lty = 3)
          legend("topright", lty = c(1,2,3), col = cols, legend = labels)
      GDD.off()
   }

   # NLOOP : Permutation Test
   if( METH !="none" & NLOOP>0) {
      perm.mat <- c(pls1$Q2[1,1], opls1$Q2[1,1], opls2$Q2[1,1])
      perm.mat <- rbind(perm.mat, foreach(i=1:NLOOP, .combine=rbind) %dopar% {
         Ys<-Yn
         Ys[,f]<-sample(Ys[,f])
         p1 <- PLS(X,X,Ys,f,ncomp,fcor=FALSE)
         o1 <- OSC(p1$model,X)
         op1 <- PLS(X,o1$Z,Ys,f,ncomp,t.ortho=o1$T,fcor=FALSE)
         o2 <- OSC(op1$model,o1$Z)
         op2 <- PLS(X,o2$Z,Ys,f,ncomp,t.ortho=o2$T,fcor=FALSE)
         c( p1$Q2[1,1], op1$Q2[1,1], op2$Q2[1,1] )
      })
      colnames(perm.mat) <- c('PLS','OSC-PLS 1','OSC-PLS 2');
         
      OUTIMG <- sprintf("F%d_PermutationTest",f)
      GDD(file = OUTIMG, type = IMGTYPE, width = gWIDTH, height = gHEIGHT)
      par(mfrow=c(3,1), ps=8, cex=0.8);
      pvalvec <- NULL
      for(i in 1:3){
         pval <- pnorm(perm.mat[1,i], mean(perm.mat[,i]), sd(perm.mat[,i]), lower.tail=F)
         pvalvec <- c( pvalvec, pval)
         kmin <- ifelse(sum(perm.mat[,i]<0)>0, 1.05 ,0.93)
         limX <-range(perm.mat[,i])*c(kmin, 1.05);
         hst <- hist(perm.mat[-1,i], breaks = "FD", freq=T, cex=1.0, xlim = limX, xaxt="n", bty="l",
                     ylab="Frequency", xlab= colnames(perm.mat)[i], col="gray",
                     main=paste0(colnames(perm.mat)[i],', ',colnames(Yn)[f], ' - P-value=',format(pval,width=8,digits=4)) );   
         ticks <- heckbert(limX[1], limX[2], 8);
         axis(1, at=ticks);
         # add the indicator using original label
         h <- max(hst$counts);
         arrows(perm.mat[1,i], h/5, perm.mat[1,i], 0, col="red", lwd=2);
         #pval <- pnorm(perm.mat[1,i], mean(perm.mat[,i]), sd(perm.mat[,i]), lower.tail=F)
         text(perm.mat[1,i], h/3, sprintf("Original \ndata \n p-value = %s \n",format(pval,width=8,digits=4)))

      }
      GDD.off()
      names(pvalvec) <- colnames(perm.mat)
   }
   
# Model information
   OUTTXT <- sprintf("F%d_PLS_model.txt",f);
   sink(OUTTXT)
   cat("########   PLS   ########\n"); cat("\n")
   print(summary(pls1$model));
   cat("\n"); cat("\n")
   cat("########   OSC-PLS   ########\n"); cat("\n")
   print(summary(opls1$model));
   cat("\n"); cat("\n")
   cat("########   OSC2-PLS   ########\n"); cat("\n")
   print(summary(opls2$model));
   cat("\n"); cat("----------------------------------\n"); cat("\n")
   print(paste('R2 Y,X =',round(sum(cor(Yf,X)^2)/p,8))); cat("\n")
   cat("EXPLAINED VARIANCES (%)\n"); cat("\n")
   print(100*round(R2V,8)); cat("\n"); cat("\n")
   #cat("EXPLAINED VARIANCES\n"); cat("\n")
   #print(round(EV,8)); cat("\n"); cat("\n")
   #cat("\n"); cat("----------------------------------\n"); cat("\n")
   #cat("PLS - Confusion Matrix: Orignal vs Predicted\n")
   #print( confusionMatrix(X, pls1$model, comp=ncomp) ); cat("\n")
   #cat("OSC-PLS - Confusion Matrix: Orignal vs Predicted\n")
   #print( confusionMatrix(osc1$Z, opls1$model, comp=ncomp) ); cat("\n")
   #cat("OSC2-PLS - Confusion Matrix: Orignal vs Predicted\n")
   #print( confusionMatrix(osc2$Z, opls2$model, comp=ncomp) ); cat("\n")
   if( METH !="none" & NLOOP>0) {
      cat("\n"); cat("----------------------------------\n"); cat("\n")
      cat("Pvalues of Permutation Test\n"); cat("\n")
      print(round(pvalvec,8)); cat("\n"); cat("\n")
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

NOX <- dim(Yn)[1]
p<-dim(X)[2]

# Depending on Factor selection
if ( length(levels(fac.v2))>1 || length(levels(fac.v1))>1 ) {
   colnames(factors) <- colFacteur
   if (is.null(colnames(factors)))
      TFAC=1
   
   if (TFAC==1 || NBFAC==1) OSCPLS(1);

   if (TFAC==2 && NBFAC==2) OSCPLS(2);
   
   if (TFAC==0 && NBFAC==2)
      pit <- foreach(i=1:NBFAC) %dopar% {  OSCPLS(i); }
}
