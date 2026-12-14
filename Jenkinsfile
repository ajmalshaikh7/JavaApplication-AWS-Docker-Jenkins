pipeline {
    agent any
    options {
        skipDefaultCheckout(true)
    }
    stages {
        stage('Checkout') {
            steps {
                checkout scm
            }
        }
        stage('Build WAR') {
            steps {
                sh 'mvn clean package'
            }
        }
        stage('Build Docker Image') {
    	    steps {
       	         sh 'docker build -t java-tomcat-app .'
    	    }	
	}	
    }
}
