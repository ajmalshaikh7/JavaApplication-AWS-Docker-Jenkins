pipeline {
    agent any

    options {
        skipDefaultCheckout(true)
        disableConcurrentBuilds()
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

        stage('Deploy Tomcat') {
            steps {
                sh '''
                    if docker container inspect java-tomcat >/dev/null 2>&1; then
                        docker rm -f java-tomcat
                    fi

                    docker run -d --name java-tomcat -p 8080:8080 java-tomcat-app
                '''
            }
        }
        stage('Check Page') {
            steps {
		sh 'sleep 5'
                sh 'curl -f http://localhost:8080/'
            }
        }
    }
}
