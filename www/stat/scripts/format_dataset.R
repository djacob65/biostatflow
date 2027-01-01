#######################################################################
## Formatting data                                                   ##
#######################################################################
## Step 1 : Mise en forme des donnees
## Objectif: mise en forme des donnees
##           passage du format long au format matrice
##
## Settings :
##  - dataIn : chemin d'acces au fichier à mettre en forme
##      "chemin/nomFichier.ext"
##  - dataOutMat : repertoire et fichier dans lesquels la matrice
##             en sortie est sauvegardee "chemin/nomFichier.ext"
##  - dataOutFact : fichier dans lequel sera sauvergarde le
##             tableau des facteurs "chemin/nomFichier.ext"
##  - sep : separateur. Par default sep=";". Si le fichier est
##      susceptible d'etre utilise sous EXCEL, privilegier le
##      separateur "\t" qui est utilise par default sous EXCEL
##
## Fichier en sortie :
##  - matrice : contient les variables (en colonne) et les valeurs d'intensite
##      pour chaque modalite de la variable de repetition (en ligne).
##  - facteurs : fichier contenant les facteurs (en colonne) pour chaque
##      valeurs de la variable de repetition (en ligne).
##  - Les formats de ces deux fichiers peuvent etre specifies par l'utilisateur
##      en modifiant l'extension dans dataOutFact et dataOutMat.
##
## Version 2.0 - Oct 2010 - CC Daniel Jacob CBiB
#######################################################################

suppressMessages(library(data.table))

############
## Script ##
############

miseEnForme<-function(dataIn,dataOutMat,dataOutFact,sep=sep){

  ## Importation du fichier sous R
  options(digits=12)
  donnees<-read.table(dataIn, sep=sep,dec='.',header=TRUE)
  colDonnees <- colnames(donnees)

  # No Factor
  if (dim(donnees)[2]==3) {
     cat('No factor\n')
     colnames(donnees)[3]<-"_"
     M <- reshape(donnees,idvar=colDonnees[1], timevar=colDonnees[2],direction="wide")
     F <- M[,1]
     VAR<-apply(t(colnames(M)),1,function(x) {substring(x,3,length(x))})
     VAR[1,1] <- colnames(F)[1]
     colnames(M) <- VAR[,1]
  }

  # One Factors
  if (dim(donnees)[2]==4) {
     cat('One factor\n')
     colnames(donnees)[4]<-"_"
     M <- reshape(donnees,idvar=c(colDonnees[1],colDonnees[2]), timevar=colDonnees[3],direction="wide")
     F <- M[,c(2,1)]
     M <- M[,2:dim(M)[2]]
     VAR<-apply(t(colnames(M)),1,function(x) {substring(x,3,length(x))})
     VAR[1,1] <- colnames(F)[1]
     colnames(M) <- VAR[,1]
  }

  # Two Factors
  if (dim(donnees)[2]==5) {
     cat('Two factors\n')
     colnames(donnees)[5]<-"_"
     M <- reshape(donnees,idvar=c(colDonnees[1],colDonnees[2],colDonnees[3]), timevar=colDonnees[4],direction="wide")
     F <- M[,c(3,1,2)]
     M <- M[,3:dim(M)[2]]
     VAR<-apply(t(colnames(M)),1,function(x) {substring(x,3,length(x))})
     VAR[1,1] <- colnames(F)[1]
     colnames(M) <- VAR[,1]
  }

  write.table(M,dataOutMat,sep=sep, quote=FALSE, row.name=FALSE)
  #fwrite(M, file=dataOutMat, append=FALSE, sep=sep,  eol="\n", na="", dec=".", row.names=FALSE, col.names=TRUE,
  #       nThread=getDTthreads(), showProgress=FALSE, verbose=FALSE)

  write.table(F,dataOutFact,sep=sep, quote=FALSE,row.names=FALSE)
  #fwrite(F, file=dataOutFact, append=FALSE, sep=sep,  eol="\n", na="", dec=".", row.names=FALSE, col.names=TRUE,
  #       nThread=getDTthreads(), showProgress=FALSE, verbose=FALSE)

  cat('Successful formatting\n')

}

miseEnForme(dataIn,dataOutMat,dataOutFact,sep=sep)

cat("Elapsed time (s)= ",proc.time()[3],"\n")
