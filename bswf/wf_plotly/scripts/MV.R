##########################################################################
## Missing Values (Filtration)                                          ##
##########################################################################
## Traitement des valeurs manquantes (Filtration)
## Objecif: Supprimer les variable où le nombre de valeurs manquantes est trop important
##
## Settings:
## 	- LAUNCH: booléen (si LAUNCH=0 le traitement des valeurs manquantes ne se fait pas)
##	- data: fichier de données en entrée
##	- facteurs: fichier des facteurs en entrée
## 	- seuil: correspond au seuil en dessous duquel on souhaite supprimer les variable = pourcentage de valeurs présentes minimal voulu par l'utilisateur
##	- nb_group: nombre de groupes minimum pour lesquel une variable doit respecter la condition du seuil pour ne pas etre supprimee (Si 0 => tous les groupes) 
##	- remp_mean: boolean (F or T) to know if the missing values will be replaced by the mean values or just deleted.
##	- na_bio: boolean (F or T) pour considerer (ou non) les NA biologiques comme des zeros. 
##	- dataOut: file with filtered data
##
## Version 2.0 - Oct 2010 - CC Daniel Jacob CBiB
###########################################################################


############
## Script ##
############

#t1<-Sys.time()
if (LAUNCH==0) {
   print("NO MV");
   quit();
}

nbgroup <- 0

misVal<-function(data,facteurs,threshold,nb_group=0,remp_mean=T,na_bio=F,dataOut)
{
  # Output file of some information
  OUTTXT <- sprintf("MV_infos.txt");
  sink(OUTTXT)

  the_zero <- 0.001

  if (na_bio==T) print('Biological NA as Zero\n')

  if (!is.data.frame(facteurs)) {
      print('no factor\n')
      # 1 seul Groupe = X
      Groups <-  rep("X",dim(data)[1])
  }

  if (dim(facteurs)[2]==2) {
      print('One factor\n')
      # facteur -> Groupes
      Groups <- facteurs[,2]
  }

  if (dim(facteurs)[2]==3) {
      print('Two factor\n')
      # Merge les facteurs -> Groupes
      Groups <- as.factor(paste(as.character(facteurs[,2]),as.character(facteurs[,3]),sep="."))
  }

  data[,1] <- Groups
  G <- unique(Groups)
  print(sprintf('Nb groups = %d',length(G)));

  nbgroup <- min(length(G),nbgroup)

  # Matrice de comptage de valite pour chaque variable dans chaque groupe
  M <- 0*c(1:(length(G)*(dim(data)[2]-1)))
  dim(M) <- c(length(G),dim(data)[2]-1)

  # Pour chaque groupe
  for (g in 1:length(G))
  {
     Ng <- dim(data[Groups==G[g],])[1]
     
     # Pour chaque variable dans le groupe
     for (i in 1:(dim(data)[2]-1)) {
         x <- data[Groups==G[g],i+1][!is.na(data[Groups==G[g],i+1])]
         Ngi <- length(x)

         # Ratio = Nb Valeurs Presentes / Taille Groupe
         ratio <- Ngi/Ng
         if (ratio>=threshold) {
             M[g,i] = 1
             if (remp_mean == TRUE) {
                 data[Groups==G[g],i+1][is.na(data[Groups==G[g],i+1])] <- mean(x)
             }
         }
         # Traite les NA Biologiques si souhaite
         if (Ngi==0 && na_bio==T) {
             data[Groups==G[g],i+1] <- the_zero*rep(1,Ng)
         }
     }
  }

  # Selectionne les variables selon le nombre de groupe valide
  # Si nbgroup==0 alors considere tous les groupes 
  colnames(M) <- colnames(data)[-1]
  S <- apply(M, 2, sum)
  if (nbgroup>0)
     dataclean <- data[,names(S[S>=nbgroup])]
  else
     dataclean <- data[,names(S[S>=length(G)])]

  delvars<-colnames(data[,names(S[S<length(G)])])
  cat("Deleted Variables = ",length(delvars),"\n"); cat("\n")
  if (length(delvars)) {
     cat(delvars); cat("\n")
  }
  cat("----------------------------------\n"); cat("\n")

  # Reconstitue la matrice finale
  mvdata <- cbind(facteurs[,1],dataclean)
  colnames(mvdata)[1] <- colnames(facteurs)[1]

  if (USE_DT==1) {
     fwrite(mvdata, file=dataOut, append=FALSE, sep=SEPCHAR,  eol="\n", na="", dec=".", row.names=FALSE, col.names=TRUE,
            nThread=getDTthreads(), showProgress=FALSE, verbose=FALSE)
  } else {
     write.table(mvdata,dataOut,sep=SEPCHAR,quote=FALSE,row.names=FALSE)
  }


  cat("The missing values have been successfully deleted\n")
  sink()

}

misVal(dataInMat,dataInFact,threshold,nbgroup,remp_mean,na_bio,dataOutMat)

#t2<-Sys.time()
#diff<-difftime(t2,t1)
#diff
