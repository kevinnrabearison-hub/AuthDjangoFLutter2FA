from rest_framework import serializers
from django.utils import timezone
from .models import User
import random
from datetime import timedelta
from django.core.mail import send_mail
from django.conf import settings

class RegisterSerializer(serializers.ModelSerializer):
    class Meta:
        model = User
        fields = ['nom', 'prenom', 'email', 'password']
        extra_kwargs = {'password': {'write_only': True}}

    def create(self, validated_data):
        user = User.objects.create_user(**validated_data)
        return user

class LoginSerializer(serializers.Serializer):
    email = serializers.EmailField()
    password = serializers.CharField(write_only=True)

    def validate(self, data):
        from django.contrib.auth import authenticate
        user = authenticate(email=data['email'], password=data['password'])
        if not user:
            raise serializers.ValidationError("Identifiants invalides")

        # Générer OTP
        otp = f"{random.randint(0, 999999):06d}"
        user.otp_code = otp
        user.otp_created_at = timezone.now()
        user.otp_attempts = 0
        user.save(update_fields=['otp_code', 'otp_created_at', 'otp_attempts'])

        # Envoi email
        send_mail(
            subject="Votre code OTP",
            message=f"Votre code OTP est: {otp} (valide 5 minutes)",
            from_email=getattr(settings, 'DEFAULT_FROM_EMAIL', 'no-reply@monapp.com'),
            recipient_list=[user.email],
            fail_silently=False,
        )
        return {"message": "OTP envoyé", "email": user.email}

class VerifyOTPSerializer(serializers.Serializer):
    email = serializers.EmailField()
    otp = serializers.CharField()

    def validate(self, data):
        try:
            user = User.objects.get(email=data['email'])
        except User.DoesNotExist:
            raise serializers.ValidationError("Utilisateur introuvable")

        # Check attempts
        if user.otp_attempts >= 5:
            raise serializers.ValidationError("Nombre maximal d'essais atteint")

        # Check expiration (5 minutes)
        from django.utils import timezone
        if not user.otp_created_at or timezone.now() - user.otp_created_at > timedelta(minutes=5):
            raise serializers.ValidationError("OTP expiré")

        if user.otp_code != data['otp']:
            user.otp_attempts += 1
            user.save(update_fields=['otp_attempts'])
            raise serializers.ValidationError("OTP incorrect")

        # Succès: réinitialiser champs otp
        user.otp_code = ''
        user.otp_attempts = 0
        user.otp_created_at = None
        user.save(update_fields=['otp_code', 'otp_attempts', 'otp_created_at'])
        data['user'] = user
        return data
